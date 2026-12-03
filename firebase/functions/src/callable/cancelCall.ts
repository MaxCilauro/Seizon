import { FieldValue } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import type { Call } from "../calls/callLifecycle";
import { findCurrentButton, writeButtonCall } from "../calls/callLifecycle";
import { firestore } from "../shared/firebaseAdmin";
import {
    requireHouseholdAdmin,
    requireNonEmptyString,
    requireSignedInUser,
} from "../shared/householdAccess";

interface CancelCallInput {
    householdIdentifier: string;
    callIdentifier: string;
}

export const cancelCall = onCall<CancelCallInput>(async (request) => {
    const userIdentifier = requireSignedInUser(request);
    const householdIdentifier = requireNonEmptyString(
        request.data?.householdIdentifier,
        "householdIdentifier",
    );
    const callIdentifier = requireNonEmptyString(
        request.data?.callIdentifier,
        "callIdentifier",
    );
    const householdReference = firestore.doc(
        `households/${householdIdentifier}`,
    );
    const callReference = householdReference
        .collection("calls")
        .doc(callIdentifier);

    const { call, currentButton } = await firestore.runTransaction(
        async (transaction) => {
            const household = requireHouseholdAdmin(
                await transaction.get(householdReference),
                userIdentifier,
            );
            const callSnapshot = await transaction.get(callReference);
            const callToCancel = callSnapshot.data() as Call | undefined;
            const button = await findCurrentButton(
                transaction,
                householdIdentifier,
            );

            if (callToCancel?.status !== "ringing") {
                throw new HttpsError(
                    "failed-precondition",
                    "The call is not ringing.",
                );
            }

            transaction.update(callReference, {
                status: "cancelled",
                cancelledAt: FieldValue.serverTimestamp(),
            });

            if (household.activeCallIdentifier === callIdentifier) {
                transaction.update(householdReference, {
                    activeCallIdentifier: null,
                });
            }

            return { call: callToCancel, currentButton: button };
        },
    );

    if (currentButton) {
        await writeButtonCall(
            currentButton.channelSecret,
            callIdentifier,
            "closed",
            call.windowEndsAt,
        );
    }

    return {};
});
