import { FieldValue } from "firebase-admin/firestore";
import type {
    DocumentSnapshot,
    Transaction,
} from "firebase-admin/firestore";
import { logger } from "firebase-functions/v2";
import { onValueCreated } from "firebase-functions/v2/database";
import { cancelRingingCall, findRingingCall } from "../calls/callLifecycle";
import type { ClaimMetadata } from "../shared/claimMetadata";
import { pendingClaimPath } from "../shared/claimMetadata";
import { firestore, realtimeDatabase } from "../shared/firebaseAdmin";
import { databaseTriggerRegion } from "../shared/globalOptions";
import { createSecretToken } from "../shared/randomIdentifiers";

interface ClaimRequest {
    hardwareAddress: string;
    firmwareVersion: string;
}

type RemovedReason = "replaced" | "claimedElsewhere";

interface ButtonToRemove {
    householdIdentifier: string;
    buttonIdentifier: string;
    removedReason: RemovedReason;
}

interface ClaimedButton {
    buttonIdentifier: string;
    channelSecret: string;
    revokedChannelSecrets: string[];
}

const buttonReferenceFor = (
    householdIdentifier: string,
    buttonIdentifier: string,
) =>
    firestore.doc(
        `households/${householdIdentifier}/buttons/${buttonIdentifier}`,
    );

const buttonSecretReferenceFor = (buttonIdentifier: string) =>
    firestore.doc(`buttonSecrets/${buttonIdentifier}`);

const findButtonsToRemove = async (
    transaction: Transaction,
    householdIdentifier: string,
    previousOwner: DocumentSnapshot,
): Promise<ButtonToRemove[]> => {
    const previousHouseholdIdentifier: string | undefined =
        previousOwner.get("householdIdentifier");
    const previousButtonIdentifier: string | undefined =
        previousOwner.get("buttonIdentifier");
    const isSameHousehold = previousHouseholdIdentifier === householdIdentifier;
    const currentButtons = await transaction.get(
        firestore
            .collection(`households/${householdIdentifier}/buttons`)
            .where("removed", "==", false),
    );
    const buttonsToRemove: ButtonToRemove[] = currentButtons.docs
        .filter((button) =>
            !isSameHousehold || button.id !== previousButtonIdentifier)
        .map((button) => ({
            householdIdentifier,
            buttonIdentifier: button.id,
            removedReason: "replaced",
        }));

    if (previousHouseholdIdentifier && previousButtonIdentifier &&
        !isSameHousehold) {
        const previousButton = await transaction.get(
            buttonReferenceFor(
                previousHouseholdIdentifier,
                previousButtonIdentifier,
            ),
        );

        if (previousButton.get("removed") === false) {
            buttonsToRemove.push({
                householdIdentifier: previousHouseholdIdentifier,
                buttonIdentifier: previousButtonIdentifier,
                removedReason: "claimedElsewhere",
            });
        }
    }

    return buttonsToRemove;
};

const claimButton = (
    metadata: ClaimMetadata,
    claimRequest: ClaimRequest,
): Promise<ClaimedButton> =>
    firestore.runTransaction(async (transaction) => {
        const { householdIdentifier } = metadata;
        const { hardwareAddress, firmwareVersion } = claimRequest;
        const hardwareReference = firestore.doc(`hardware/${hardwareAddress}`);
        const previousOwner = await transaction.get(hardwareReference);
        const reusedButtonIdentifier: string | undefined =
            previousOwner.get("householdIdentifier") === householdIdentifier ?
                previousOwner.get("buttonIdentifier") :
                undefined;
        const buttonsToRemove = await findButtonsToRemove(
            transaction,
            householdIdentifier,
            previousOwner,
        );
        const buttonIdentifiersToRevoke = [
            ...buttonsToRemove.map((button) => button.buttonIdentifier),
            ...(reusedButtonIdentifier ? [reusedButtonIdentifier] : []),
        ];
        const buttonSecretsToRevoke = await Promise.all(
            buttonIdentifiersToRevoke.map((buttonIdentifier) =>
                transaction.get(buttonSecretReferenceFor(buttonIdentifier))),
        );
        const householdsLosingAButton = [
            ...new Set(buttonsToRemove.map((button) =>
                button.householdIdentifier)),
        ];
        const ringingCalls = await Promise.all(
            householdsLosingAButton.map((affectedHouseholdIdentifier) =>
                findRingingCall(transaction, affectedHouseholdIdentifier)),
        );

        for (const button of buttonsToRemove) {
            transaction.update(
                buttonReferenceFor(
                    button.householdIdentifier,
                    button.buttonIdentifier,
                ),
                {
                    removed: true,
                    removedReason: button.removedReason,
                    removedAt: FieldValue.serverTimestamp(),
                },
            );
        }

        for (const ringingCall of ringingCalls) {
            if (ringingCall) {
                cancelRingingCall(transaction, ringingCall);
            }
        }

        const channelSecret = createSecretToken();
        const buttonIdentifier = reusedButtonIdentifier ??
            firestore
                .collection(`households/${householdIdentifier}/buttons`)
                .doc().id;
        const buttonReference = buttonReferenceFor(
            householdIdentifier,
            buttonIdentifier,
        );

        if (reusedButtonIdentifier) {
            transaction.update(buttonReference, {
                firmwareVersion,
                removed: false,
                removedReason: FieldValue.delete(),
                removedAt: FieldValue.delete(),
            });
        } else {
            transaction.create(buttonReference, {
                hardwareAddress,
                firmwareVersion,
                removed: false,
                createdAt: FieldValue.serverTimestamp(),
            });
            transaction.set(hardwareReference, {
                householdIdentifier,
                buttonIdentifier,
            });
        }

        transaction.set(buttonSecretReferenceFor(buttonIdentifier), {
            channelSecret,
            hardwareAddress,
            householdIdentifier,
        });

        return {
            buttonIdentifier,
            channelSecret,
            revokedChannelSecrets: buttonSecretsToRevoke
                .map((buttonSecret) => buttonSecret.get("channelSecret"))
                .filter(Boolean),
        };
    });

const openChannel = async (
    claimToken: string,
    metadata: ClaimMetadata,
    claimedButton: ClaimedButton,
) => {
    const { buttonIdentifier, channelSecret, revokedChannelSecrets } =
        claimedButton;
    const updates: Record<string, unknown> = {
        [`deviceMap/${channelSecret}`]: {
            householdIdentifier: metadata.householdIdentifier,
            buttonIdentifier,
        },
        [`claims/${claimToken}/response`]: { channelSecret },
    };

    for (const revokedChannelSecret of revokedChannelSecrets) {
        updates[`deviceMap/${revokedChannelSecret}`] = null;
        updates[`devices/${revokedChannelSecret}`] = null;
    }

    await realtimeDatabase.ref().update(updates);
};

const failClaim = (metadata: ClaimMetadata, error: string) =>
    firestore.doc(pendingClaimPath(metadata)).update({
        status: "failed",
        error,
    });

export const onClaimRequest = onValueCreated(
    {
        ref: "/claims/{claimToken}/request",
        region: databaseTriggerRegion,
    },
    async (event) => {
        const { claimToken } = event.params;
        const metadataSnapshot = await realtimeDatabase
            .ref(`claims/${claimToken}/metadata`)
            .get();
        const metadata = metadataSnapshot.val() as ClaimMetadata | null;

        if (!metadata) {
            logger.warn("Claim request without metadata.");

            return;
        }

        if (metadata.expiresAt < Date.parse(event.time)) {
            await failClaim(metadata, "expired");

            return;
        }

        try {
            const claimedButton = await claimButton(
                metadata,
                event.data.val() as ClaimRequest,
            );

            await openChannel(claimToken, metadata, claimedButton);
        } catch (error) {
            logger.error("Claim request failed.", {
                claimIdentifier: metadata.claimIdentifier,
                error: String(error),
            });
            await failClaim(metadata, "internal");
        }
    },
);
