import { Timestamp } from "firebase-admin/firestore";

export const ANSWER_TOLERANCE_SECONDS = 10;

export const MILLISECONDS_PER_SECOND = 1000;

export type CallStatus = "ringing" | "answered" | "cancelled" | "expired";

export interface Call {
    requestedAt: Timestamp;
    windowMinutes: number;
    windowEndsAt: Timestamp;
    status: CallStatus;
}

export const answerDeadline = (call: Call): Timestamp =>
    Timestamp.fromMillis(
        call.windowEndsAt.toMillis() +
        ANSWER_TOLERANCE_SECONDS * MILLISECONDS_PER_SECOND,
    );

export const isPastAnswerDeadline = (call: Call, instant: Timestamp) =>
    instant.toMillis() > answerDeadline(call).toMillis();
