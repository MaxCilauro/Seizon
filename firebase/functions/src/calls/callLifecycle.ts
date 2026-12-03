import { HttpsError } from "firebase-functions/v2/https";
import type {
    DocumentReference,
    Timestamp,
    Transaction,
} from "firebase-admin/firestore";
import { firestore, realtimeDatabase } from "../shared/firebaseAdmin";
import type { Call } from "./callTiming";
import { MILLISECONDS_PER_SECOND, answerDeadline } from "./callTiming";

export type ButtonCallState = "open" | "closed";

export interface CurrentButton {
    buttonIdentifier: string;
    channelSecret: string;
}

export const expireCall = (
    transaction: Transaction,
    callReference: DocumentReference,
    call: Call,
) =>
    transaction.update(callReference, {
        status: "expired",
        expiredAt: answerDeadline(call),
    });

export const findCurrentButton = async (
    transaction: Transaction,
    householdIdentifier: string,
): Promise<CurrentButton | null> => {
    const buttons = await transaction.get(
        firestore
            .collection(`households/${householdIdentifier}/buttons`)
            .where("removed", "==", false)
            .limit(1),
    );

    if (buttons.empty) {
        return null;
    }

    const buttonIdentifier = buttons.docs[0].id;
    const buttonSecret = await transaction.get(
        firestore.doc(`buttonSecrets/${buttonIdentifier}`),
    );

    return {
        buttonIdentifier,
        channelSecret: buttonSecret.get("channelSecret"),
    };
};

export const requireCurrentButton = async (
    transaction: Transaction,
    householdIdentifier: string,
): Promise<CurrentButton> => {
    const currentButton = await findCurrentButton(
        transaction,
        householdIdentifier,
    );

    if (!currentButton) {
        throw new HttpsError("failed-precondition", "No button added yet.");
    }

    return currentButton;
};

export const writeButtonCall = (
    channelSecret: string,
    callIdentifier: string,
    state: ButtonCallState,
    windowEndsAt: Timestamp,
) =>
    realtimeDatabase.ref(`devices/${channelSecret}/toDevice/calls`).set({
        [callIdentifier]: {
            state,
            windowEndsAt: Math.ceil(
                windowEndsAt.toMillis() / MILLISECONDS_PER_SECOND,
            ),
        },
    });
