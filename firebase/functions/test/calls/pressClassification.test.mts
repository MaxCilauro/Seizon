import assert from "node:assert/strict";
import { test } from "node:test";
import { Timestamp } from "firebase-admin/firestore";
import { classifyPress } from "../../lib/calls/pressClassification.js";

const requestedAt = Timestamp.fromDate(new Date("2026-12-03T14:00:00Z"));
const windowEndsAt = Timestamp.fromDate(new Date("2026-12-03T14:15:00Z"));

const callWithStatus = (status: string) =>
    ({
        requestedAt,
        windowMinutes: 15,
        windowEndsAt,
        status,
    }) as never;

const millisecondsAfterWindowEnd = (milliseconds: number) =>
    Timestamp.fromMillis(windowEndsAt.toMillis() + milliseconds);

test("rule 1: a press during the window answers the call", () => {
    const receivedAt = Timestamp.fromDate(new Date("2026-12-03T14:02:10Z"));

    assert.deepEqual(classifyPress(callWithStatus("ringing"), receivedAt), {
        kind: "duringCall",
        responseSeconds: 130,
    });
});

test("rule 1: a press exactly at windowEndsAt + 10 s still answers", () => {
    assert.deepEqual(
        classifyPress(
            callWithStatus("ringing"),
            millisecondsAfterWindowEnd(10000),
        ),
        { kind: "duringCall", responseSeconds: 910 },
    );
});

test("rule 2: a press 1 ms after windowEndsAt + 10 s expires the call", () => {
    assert.deepEqual(
        classifyPress(
            callWithStatus("ringing"),
            millisecondsAfterWindowEnd(10001),
        ),
        { kind: "outsideCall", expiresActiveCall: true },
    );
});

test("rule 2: a press with no active call is outside a call", () => {
    assert.deepEqual(
        classifyPress(undefined, millisecondsAfterWindowEnd(0)),
        { kind: "outsideCall", expiresActiveCall: false },
    );
});

test("rule 2: a call that is no longer ringing is not touched", () => {
    for (const status of ["answered", "cancelled", "expired"]) {
        assert.deepEqual(
            classifyPress(
                callWithStatus(status),
                millisecondsAfterWindowEnd(0),
            ),
            { kind: "outsideCall", expiresActiveCall: false },
        );
    }
});
