import { FieldValue } from "firebase-admin/firestore";
import { logger } from "firebase-functions/v2";
import { onValueCreated } from "firebase-functions/v2/database";
import type { ClaimMetadata } from "../shared/claimMetadata";
import { pendingClaimPath } from "../shared/claimMetadata";
import { firestore, realtimeDatabase } from "../shared/firebaseAdmin";
import { databaseTriggerRegion } from "../shared/globalOptions";
import { createSecretToken } from "../shared/randomIdentifiers";

interface ClaimRequest {
    hardwareAddress: string;
    firmwareVersion: string;
}

interface ClaimedButton {
    buttonIdentifier: string;
    channelSecret: string;
    previousChannelSecret?: string;
}

const claimButton = (
    metadata: ClaimMetadata,
    claimRequest: ClaimRequest,
): Promise<ClaimedButton> =>
    firestore.runTransaction(async (transaction) => {
        const { householdIdentifier } = metadata;
        const { hardwareAddress, firmwareVersion } = claimRequest;
        const hardwareReference = firestore.doc(`hardware/${hardwareAddress}`);
        const hardware = await transaction.get(hardwareReference);
        const channelSecret = createSecretToken();

        if (hardware.get("householdIdentifier") === householdIdentifier) {
            const buttonIdentifier: string = hardware.get("buttonIdentifier");
            const buttonSecretReference = firestore.doc(
                `buttonSecrets/${buttonIdentifier}`,
            );
            const buttonSecret = await transaction.get(buttonSecretReference);

            transaction.update(
                firestore.doc(
                    `households/${householdIdentifier}` +
                    `/buttons/${buttonIdentifier}`,
                ),
                {
                    firmwareVersion,
                    removed: false,
                    removedReason: FieldValue.delete(),
                    removedAt: FieldValue.delete(),
                },
            );
            transaction.set(buttonSecretReference, {
                channelSecret,
                hardwareAddress,
                householdIdentifier,
            });

            return {
                buttonIdentifier,
                channelSecret,
                previousChannelSecret: buttonSecret.get("channelSecret"),
            };
        }

        const buttonReference = firestore
            .collection(`households/${householdIdentifier}/buttons`)
            .doc();
        const buttonIdentifier = buttonReference.id;

        transaction.create(buttonReference, {
            hardwareAddress,
            firmwareVersion,
            removed: false,
            createdAt: FieldValue.serverTimestamp(),
        });
        transaction.set(firestore.doc(`buttonSecrets/${buttonIdentifier}`), {
            channelSecret,
            hardwareAddress,
            householdIdentifier,
        });
        transaction.set(hardwareReference, {
            householdIdentifier,
            buttonIdentifier,
        });

        return { buttonIdentifier, channelSecret };
    });

const openChannel = async (
    claimToken: string,
    metadata: ClaimMetadata,
    claimedButton: ClaimedButton,
) => {
    const { buttonIdentifier, channelSecret, previousChannelSecret } =
        claimedButton;
    const updates: Record<string, unknown> = {
        [`deviceMap/${channelSecret}`]: {
            householdIdentifier: metadata.householdIdentifier,
            buttonIdentifier,
        },
        [`claims/${claimToken}/response`]: { channelSecret },
    };

    if (previousChannelSecret) {
        updates[`deviceMap/${previousChannelSecret}`] = null;
        updates[`devices/${previousChannelSecret}`] = null;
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
