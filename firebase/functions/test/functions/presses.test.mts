import assert from "node:assert/strict";
import { test } from "node:test";
import { Timestamp } from "firebase-admin/firestore";
import { onDeviceEvent, requestPressNow } from "../../lib/index.js";
import { firestore, realtimeDatabase } from "../../lib/shared/firebaseAdmin.js";
import {
    callAsUser,
    newHouseholdWithButton,
    runDatabaseTrigger,
} from "./testHelpers.mts";

let eventSequence = 0;

const newEventIdentifier = () => `test-${++eventSequence}-${Date.now()}`;

const pressButton = async (
    channelSecret: string,
    eventIdentifier = newEventIdentifier(),
    receivedAt = new Date(),
) => {
    const path =
        `devices/${channelSecret}/fromDevice/events/${eventIdentifier}`;

    await realtimeDatabase.ref(path).set({ type: "press" });
    await runDatabaseTrigger(
        onDeviceEvent,
        path,
        { channelSecret, eventIdentifier },
        receivedAt,
    );

    return eventIdentifier;
};

const requestCall = async (
    userIdentifier: string,
    householdIdentifier: string,
) => {
    const { callIdentifier } = await callAsUser(
        requestPressNow,
        userIdentifier,
        { householdIdentifier, windowMinutes: 15 },
    ) as { callIdentifier: string };

    return callIdentifier;
};

const readCall = (householdIdentifier: string, callIdentifier: string) =>
    firestore
        .doc(`households/${householdIdentifier}/calls/${callIdentifier}`)
        .get();

const readPresses = (householdIdentifier: string) =>
    firestore.collection(`households/${householdIdentifier}/presses`).get();

const readHousehold = (householdIdentifier: string) =>
    firestore.doc(`households/${householdIdentifier}`).get();

const readButtonCall = async (
    channelSecret: string,
    callIdentifier: string,
) => {
    const buttonCall = await realtimeDatabase
        .ref(`devices/${channelSecret}/toDevice/calls/${callIdentifier}`)
        .get();

    return buttonCall.val();
};

const readEvents = async (channelSecret: string) => {
    const events = await realtimeDatabase
        .ref(`devices/${channelSecret}/fromDevice/events`)
        .get();

    return events.val();
};

const buttonIdentifierOf = async (channelSecret: string) => {
    const deviceMapEntry = await realtimeDatabase
        .ref(`deviceMap/${channelSecret}`)
        .get();

    return deviceMapEntry.child("buttonIdentifier").val() as string;
};

test("a press during a ringing call answers it", async () => {
    const { userIdentifier, householdIdentifier, channelSecret } =
        await newHouseholdWithButton();
    const callIdentifier = await requestCall(
        userIdentifier,
        householdIdentifier,
    );
    const callBefore = await readCall(householdIdentifier, callIdentifier);
    const requestedAt: Timestamp = callBefore.get("requestedAt");
    const receivedAt = new Date(requestedAt.toMillis() + 130000);

    const eventIdentifier = await pressButton(
        channelSecret,
        undefined,
        receivedAt,
    );
    const call = await readCall(householdIdentifier, callIdentifier);
    const household = await readHousehold(householdIdentifier);
    const presses = await readPresses(householdIdentifier);
    const buttonIdentifier = await buttonIdentifierOf(channelSecret);

    assert.equal(call.get("status"), "answered");
    assert.equal(call.get("answeredAt").toMillis(), receivedAt.getTime());
    assert.equal(call.get("responseSeconds"), 130);
    assert.equal(household.get("activeCallIdentifier"), null);
    assert.equal(presses.size, 1);
    assert.equal(
        presses.docs[0].id,
        `${buttonIdentifier}_${eventIdentifier}`,
    );
    assert.deepEqual(presses.docs[0].data(), {
        receivedAt: Timestamp.fromDate(receivedAt),
        buttonIdentifier,
        kind: "duringCall",
        callIdentifier,
    });
    assert.equal(
        (await readButtonCall(channelSecret, callIdentifier)).state,
        "closed",
    );
    assert.equal(await readEvents(channelSecret), null);
});

test("a press with no call is outside a call", async () => {
    const { householdIdentifier, channelSecret } =
        await newHouseholdWithButton();

    await pressButton(channelSecret);

    const presses = await readPresses(householdIdentifier);

    assert.equal(presses.size, 1);
    assert.equal(presses.docs[0].get("kind"), "outsideCall");
    assert.equal(presses.docs[0].get("callIdentifier"), null);
    assert.equal(await readEvents(channelSecret), null);
});

test("a press after windowEndsAt + 10 s expires the call", async () => {
    const { userIdentifier, householdIdentifier, channelSecret } =
        await newHouseholdWithButton();
    const callIdentifier = await requestCall(
        userIdentifier,
        householdIdentifier,
    );
    const callBefore = await readCall(householdIdentifier, callIdentifier);
    const windowEndsAt: Timestamp = callBefore.get("windowEndsAt");

    await pressButton(
        channelSecret,
        undefined,
        new Date(windowEndsAt.toMillis() + 10001),
    );

    const call = await readCall(householdIdentifier, callIdentifier);
    const household = await readHousehold(householdIdentifier);
    const presses = await readPresses(householdIdentifier);

    assert.equal(call.get("status"), "expired");
    assert.equal(
        call.get("expiredAt").toMillis(),
        windowEndsAt.toMillis() + 10000,
    );
    assert.equal(household.get("activeCallIdentifier"), null);
    assert.equal(presses.docs[0].get("kind"), "outsideCall");
    assert.equal(presses.docs[0].get("callIdentifier"), null);
    assert.equal(
        (await readButtonCall(channelSecret, callIdentifier)).state,
        "closed",
    );
});

test("the same event written twice counts once", async () => {
    const { householdIdentifier, channelSecret } =
        await newHouseholdWithButton();
    const eventIdentifier = newEventIdentifier();

    await pressButton(channelSecret, eventIdentifier);
    await pressButton(channelSecret, eventIdentifier);

    const presses = await readPresses(householdIdentifier);

    assert.equal(presses.size, 1);
    assert.equal(await readEvents(channelSecret), null);
});

test("an event on an unknown channel is dropped", async () => {
    const channelSecret = "unknownChannelSecret00";

    await pressButton(channelSecret);

    assert.equal(await readEvents(channelSecret), null);
});
