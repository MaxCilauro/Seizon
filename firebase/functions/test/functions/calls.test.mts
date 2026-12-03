import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { test } from "node:test";
import { Timestamp } from "firebase-admin/firestore";
import { cancelCall, requestPressNow } from "../../lib/index.js";
import { firestore, realtimeDatabase } from "../../lib/shared/firebaseAdmin.js";
import {
    callAsUser,
    newHousehold,
    newHouseholdWithButton,
} from "./testHelpers.mts";

const requestCall = async (
    userIdentifier: string,
    householdIdentifier: string,
    windowMinutes: unknown = 15,
) => {
    const { callIdentifier } = await callAsUser(
        requestPressNow,
        userIdentifier,
        { householdIdentifier, windowMinutes },
    ) as { callIdentifier: string };

    return callIdentifier;
};

const cancel = (
    userIdentifier: string,
    householdIdentifier: string,
    callIdentifier: string,
) =>
    callAsUser(
        cancelCall,
        userIdentifier,
        { householdIdentifier, callIdentifier },
    ) as Promise<unknown>;

const readHousehold = (householdIdentifier: string) =>
    firestore.doc(`households/${householdIdentifier}`).get();

const readCall = (householdIdentifier: string, callIdentifier: string) =>
    firestore
        .doc(`households/${householdIdentifier}/calls/${callIdentifier}`)
        .get();

const readButtonCalls = async (channelSecret: string) => {
    const calls = await realtimeDatabase
        .ref(`devices/${channelSecret}/toDevice/calls`)
        .get();

    return calls.val();
};

test("requestPressNow rings the button", async () => {
    const { userIdentifier, householdIdentifier, channelSecret } =
        await newHouseholdWithButton();

    const callIdentifier = await requestCall(
        userIdentifier,
        householdIdentifier,
        15,
    );
    const call = await readCall(householdIdentifier, callIdentifier);
    const household = await readHousehold(householdIdentifier);
    const requestedAt: Timestamp = call.get("requestedAt");
    const windowEndsAt: Timestamp = call.get("windowEndsAt");

    assert.match(callIdentifier, /^[a-z0-9]{10}$/);
    assert.equal(call.get("status"), "ringing");
    assert.equal(call.get("windowMinutes"), 15);
    assert.equal(
        windowEndsAt.toMillis() - requestedAt.toMillis(),
        15 * 60 * 1000,
    );
    assert.equal(household.get("activeCallIdentifier"), callIdentifier);
    assert.deepEqual(await readButtonCalls(channelSecret), {
        [callIdentifier]: {
            state: "open",
            windowEndsAt: Math.ceil(windowEndsAt.toMillis() / 1000),
        },
    });
});

test("requestPressNow rejects an invalid window", async () => {
    const { userIdentifier, householdIdentifier } =
        await newHouseholdWithButton();

    for (const windowMinutes of [0, 241, 1.5, "15", null]) {
        await assert.rejects(
            requestCall(userIdentifier, householdIdentifier, windowMinutes),
            { code: "invalid-argument" },
        );
    }
});

test("requestPressNow needs a button", async () => {
    const { userIdentifier, householdIdentifier } = await newHousehold();

    await assert.rejects(
        requestCall(userIdentifier, householdIdentifier),
        { code: "failed-precondition" },
    );
});

test("requestPressNow rejects callers who are not the admin", async () => {
    const { householdIdentifier } = await newHouseholdWithButton();

    await assert.rejects(
        requestCall(`user-${randomUUID()}`, householdIdentifier),
        { code: "permission-denied" },
    );
});

test("requestPressNow rejects a second call while one is ringing",
    async () => {
        const { userIdentifier, householdIdentifier } =
            await newHouseholdWithButton();

        await requestCall(userIdentifier, householdIdentifier);

        await assert.rejects(
            requestCall(userIdentifier, householdIdentifier),
            { code: "failed-precondition" },
        );
    });

test("a call within the 10 s tolerance still blocks a new one", async () => {
    const { userIdentifier, householdIdentifier } =
        await newHouseholdWithButton();
    const callIdentifier = await requestCall(
        userIdentifier,
        householdIdentifier,
    );

    await firestore
        .doc(`households/${householdIdentifier}/calls/${callIdentifier}`)
        .update({ windowEndsAt: Timestamp.fromMillis(Date.now() - 5000) });

    await assert.rejects(
        requestCall(userIdentifier, householdIdentifier),
        { code: "failed-precondition" },
    );
});

test("requestPressNow expires a call past its window plus 10 s",
    async () => {
        const { userIdentifier, householdIdentifier, channelSecret } =
            await newHouseholdWithButton();
        const oldCallIdentifier = await requestCall(
            userIdentifier,
            householdIdentifier,
        );
        const pastWindowEndsAt = Timestamp.fromMillis(Date.now() - 11000);

        await firestore
            .doc(
                `households/${householdIdentifier}` +
                `/calls/${oldCallIdentifier}`,
            )
            .update({ windowEndsAt: pastWindowEndsAt });

        const newCallIdentifier = await requestCall(
            userIdentifier,
            householdIdentifier,
        );
        const oldCall = await readCall(householdIdentifier, oldCallIdentifier);
        const household = await readHousehold(householdIdentifier);
        const buttonCalls = await readButtonCalls(channelSecret);

        assert.equal(oldCall.get("status"), "expired");
        assert.equal(
            oldCall.get("expiredAt").toMillis(),
            pastWindowEndsAt.toMillis() + 10000,
        );
        assert.equal(household.get("activeCallIdentifier"), newCallIdentifier);
        assert.deepEqual(Object.keys(buttonCalls), [newCallIdentifier]);
        assert.equal(buttonCalls[newCallIdentifier].state, "open");
    });

test("cancelCall closes the call on the button", async () => {
    const { userIdentifier, householdIdentifier, channelSecret } =
        await newHouseholdWithButton();
    const callIdentifier = await requestCall(
        userIdentifier,
        householdIdentifier,
    );

    await cancel(userIdentifier, householdIdentifier, callIdentifier);

    const call = await readCall(householdIdentifier, callIdentifier);
    const household = await readHousehold(householdIdentifier);
    const buttonCalls = await readButtonCalls(channelSecret);

    assert.equal(call.get("status"), "cancelled");
    assert.ok(call.get("cancelledAt"));
    assert.equal(household.get("activeCallIdentifier"), null);
    assert.equal(buttonCalls[callIdentifier].state, "closed");
});

test("cancelCall only cancels a ringing call", async () => {
    const { userIdentifier, householdIdentifier } =
        await newHouseholdWithButton();
    const callIdentifier = await requestCall(
        userIdentifier,
        householdIdentifier,
    );

    await cancel(userIdentifier, householdIdentifier, callIdentifier);

    await assert.rejects(
        cancel(userIdentifier, householdIdentifier, callIdentifier),
        { code: "failed-precondition" },
    );
    await assert.rejects(
        cancel(userIdentifier, householdIdentifier, "missingcall"),
        { code: "failed-precondition" },
    );
});

test("cancelCall rejects callers who are not the admin", async () => {
    const { userIdentifier, householdIdentifier } =
        await newHouseholdWithButton();
    const callIdentifier = await requestCall(
        userIdentifier,
        householdIdentifier,
    );

    await assert.rejects(
        cancel(`user-${randomUUID()}`, householdIdentifier, callIdentifier),
        { code: "permission-denied" },
    );
});
