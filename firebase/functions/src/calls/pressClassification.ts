import type { Timestamp } from "firebase-admin/firestore";
import type { Call } from "./callTiming";
import { MILLISECONDS_PER_SECOND, isPastAnswerDeadline } from "./callTiming";

export type PressClassification =
    | { kind: "duringCall"; responseSeconds: number }
    | { kind: "outsideCall"; expiresActiveCall: boolean };

export const classifyPress = (
    activeCall: Call | undefined,
    receivedAt: Timestamp,
): PressClassification => {
    if (activeCall?.status !== "ringing") {
        return { kind: "outsideCall", expiresActiveCall: false };
    }

    if (isPastAnswerDeadline(activeCall, receivedAt)) {
        return { kind: "outsideCall", expiresActiveCall: true };
    }

    const responseSeconds = Math.round(
        (receivedAt.toMillis() - activeCall.requestedAt.toMillis()) /
        MILLISECONDS_PER_SECOND,
    );

    return { kind: "duringCall", responseSeconds };
};
