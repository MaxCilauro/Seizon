import assert from "node:assert/strict";
import { test } from "node:test";
import { requestPressNow } from "../../lib/index.js";
import { firestore, realtimeDatabase } from "../../lib/shared/firebaseAdmin.js";
import {
    callAsUser,
    claimHardware,
    newHardwareAddress,
    newHousehold,
} from "./testHelpers.mts";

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

const readButton = (householdIdentifier: string, buttonIdentifier: string) =>
    firestore
        .doc(`households/${householdIdentifier}/buttons/${buttonIdentifier}`)
        .get();

const readCall = (householdIdentifier: string, callIdentifier: string) =>
    firestore
        .doc(`households/${householdIdentifier}/calls/${callIdentifier}`)
        .get();

const readActiveCallIdentifier = async (householdIdentifier: string) => {
    const household = await firestore
        .doc(`households/${householdIdentifier}`)
        .get();

    return household.get("activeCallIdentifier");
};

const isChannelOpen = async (channelSecret: string) => {
    const deviceMapEntry = await realtimeDatabase
        .ref(`deviceMap/${channelSecret}`)
        .get();
    const device = await realtimeDatabase
        .ref(`devices/${channelSecret}`)
        .get();

    return deviceMapEntry.exists() || device.exists();
};

const currentButtonIdentifiers = async (householdIdentifier: string) => {
    const buttons = await firestore
        .collection(`households/${householdIdentifier}/buttons`)
        .where("removed", "==", false)
        .get();

    return buttons.docs.map((button) => button.id);
};

test("a new button replaces the household's old one", async () => {
    const { userIdentifier, householdIdentifier } = await newHousehold();
    const oldButton = await claimHardware(
        userIdentifier,
        householdIdentifier,
        newHardwareAddress(),
    );
    const callIdentifier = await requestCall(
        userIdentifier,
        householdIdentifier,
    );

    const newButton = await claimHardware(
        userIdentifier,
        householdIdentifier,
        newHardwareAddress(),
    );
    const removedButton = await readButton(
        householdIdentifier,
        oldButton.buttonIdentifier,
    );
    const call = await readCall(householdIdentifier, callIdentifier);

    assert.equal(removedButton.get("removed"), true);
    assert.equal(removedButton.get("removedReason"), "replaced");
    assert.ok(removedButton.get("removedAt"));
    assert.equal(call.get("status"), "cancelled");
    assert.ok(call.get("cancelledAt"));
    assert.equal(await readActiveCallIdentifier(householdIdentifier), null);
    assert.equal(await isChannelOpen(oldButton.channelSecret), false);
    assert.equal(await isChannelOpen(newButton.channelSecret), true);
    assert.deepEqual(
        await currentButtonIdentifiers(householdIdentifier),
        [newButton.buttonIdentifier],
    );
});

test("hardware claimed by another household is removed there",
    async () => {
        const hardwareAddress = newHardwareAddress();
        const firstOwner = await newHousehold();
        const secondOwner = await newHousehold();
        const firstButton = await claimHardware(
            firstOwner.userIdentifier,
            firstOwner.householdIdentifier,
            hardwareAddress,
        );
        const callIdentifier = await requestCall(
            firstOwner.userIdentifier,
            firstOwner.householdIdentifier,
        );

        const secondButton = await claimHardware(
            secondOwner.userIdentifier,
            secondOwner.householdIdentifier,
            hardwareAddress,
        );
        const removedButton = await readButton(
            firstOwner.householdIdentifier,
            firstButton.buttonIdentifier,
        );
        const call = await readCall(
            firstOwner.householdIdentifier,
            callIdentifier,
        );
        const hardware = await firestore
            .doc(`hardware/${hardwareAddress}`)
            .get();

        assert.equal(removedButton.get("removed"), true);
        assert.equal(removedButton.get("removedReason"), "claimedElsewhere");
        assert.equal(call.get("status"), "cancelled");
        assert.equal(
            await readActiveCallIdentifier(firstOwner.householdIdentifier),
            null,
        );
        assert.equal(await isChannelOpen(firstButton.channelSecret), false);
        assert.notEqual(
            secondButton.buttonIdentifier,
            firstButton.buttonIdentifier,
        );
        assert.deepEqual(hardware.data(), {
            householdIdentifier: secondOwner.householdIdentifier,
            buttonIdentifier: secondButton.buttonIdentifier,
        });
        assert.deepEqual(
            await currentButtonIdentifiers(secondOwner.householdIdentifier),
            [secondButton.buttonIdentifier],
        );
    });

test("re-adding a replaced button brings it back and replaces the other",
    async () => {
        const { userIdentifier, householdIdentifier } = await newHousehold();
        const firstHardwareAddress = newHardwareAddress();
        const firstButton = await claimHardware(
            userIdentifier,
            householdIdentifier,
            firstHardwareAddress,
        );
        const secondButton = await claimHardware(
            userIdentifier,
            householdIdentifier,
            newHardwareAddress(),
        );

        const restoredButton = await claimHardware(
            userIdentifier,
            householdIdentifier,
            firstHardwareAddress,
        );
        const restored = await readButton(
            householdIdentifier,
            restoredButton.buttonIdentifier,
        );
        const replaced = await readButton(
            householdIdentifier,
            secondButton.buttonIdentifier,
        );

        assert.equal(
            restoredButton.buttonIdentifier,
            firstButton.buttonIdentifier,
        );
        assert.equal(restored.get("removed"), false);
        assert.equal(restored.get("removedReason"), undefined);
        assert.equal(restored.get("removedAt"), undefined);
        assert.equal(replaced.get("removedReason"), "replaced");
        assert.equal(await isChannelOpen(secondButton.channelSecret), false);
        assert.deepEqual(
            await currentButtonIdentifiers(householdIdentifier),
            [firstButton.buttonIdentifier],
        );
    });

test("claiming hardware already removed elsewhere leaves that household alone",
    async () => {
        const firstHardwareAddress = newHardwareAddress();
        const firstOwner = await newHousehold();
        const secondOwner = await newHousehold();
        const replacedButton = await claimHardware(
            firstOwner.userIdentifier,
            firstOwner.householdIdentifier,
            firstHardwareAddress,
        );
        const currentButton = await claimHardware(
            firstOwner.userIdentifier,
            firstOwner.householdIdentifier,
            newHardwareAddress(),
        );
        const callIdentifier = await requestCall(
            firstOwner.userIdentifier,
            firstOwner.householdIdentifier,
        );

        await claimHardware(
            secondOwner.userIdentifier,
            secondOwner.householdIdentifier,
            firstHardwareAddress,
        );

        const stillReplaced = await readButton(
            firstOwner.householdIdentifier,
            replacedButton.buttonIdentifier,
        );
        const call = await readCall(
            firstOwner.householdIdentifier,
            callIdentifier,
        );

        assert.equal(stillReplaced.get("removedReason"), "replaced");
        assert.equal(call.get("status"), "ringing");
        assert.equal(await isChannelOpen(currentButton.channelSecret), true);
        assert.deepEqual(
            await currentButtonIdentifiers(firstOwner.householdIdentifier),
            [currentButton.buttonIdentifier],
        );
    });
