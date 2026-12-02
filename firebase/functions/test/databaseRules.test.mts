import { readFileSync } from "node:fs";
import { after, afterEach, before, beforeEach, test } from "node:test";
import {
    assertFails,
    assertSucceeds,
    initializeTestEnvironment,
} from "@firebase/rules-unit-testing";
import type { RulesTestEnvironment } from "@firebase/rules-unit-testing";

const knownChannelSecret = "knownChannelSecret0000";
const unknownChannelSecret = "unknownChannelSecret00";
const openClaimToken = "openClaimToken00000000";
const expiredClaimToken = "expiredClaimToken00000";
const answeredClaimToken = "answeredClaimToken0000";
const validClaimRequest = {
    hardwareAddress: "a1b2c3d4e5f6",
    firmwareVersion: "0.1.0",
};
const fifteenMinutesInMilliseconds = 15 * 60 * 1000;

let testEnvironment: RulesTestEnvironment;

const buttonDatabase = () =>
    testEnvironment.unauthenticatedContext().database();

before(async () => {
    testEnvironment = await initializeTestEnvironment({
        projectId: "demo-seizon",
        database: {
            rules: readFileSync(
                new URL("../../database.rules.json", import.meta.url),
                "utf8",
            ),
        },
    });
});

beforeEach(async () => {
    await testEnvironment.withSecurityRulesDisabled(async (adminContext) => {
        await adminContext.database().ref().set({
            deviceMap: {
                [knownChannelSecret]: {
                    householdIdentifier: "household",
                    buttonIdentifier: "button",
                },
            },
            devices: {
                [knownChannelSecret]: {
                    toDevice: {
                        calls: { call: { state: "open", windowEndsAt: 1 } },
                    },
                },
            },
            claims: {
                [openClaimToken]: {
                    metadata: {
                        householdIdentifier: "household",
                        claimIdentifier: "openClaim",
                        expiresAt: Date.now() + fifteenMinutesInMilliseconds,
                    },
                },
                [expiredClaimToken]: {
                    metadata: {
                        householdIdentifier: "household",
                        claimIdentifier: "expiredClaim",
                        expiresAt: Date.now() - 1000,
                    },
                },
                [answeredClaimToken]: {
                    metadata: {
                        householdIdentifier: "household",
                        claimIdentifier: "answeredClaim",
                        expiresAt: Date.now() + fifteenMinutesInMilliseconds,
                    },
                    request: validClaimRequest,
                    response: { channelSecret: knownChannelSecret },
                },
            },
        });
    });
});

afterEach(async () => {
    await testEnvironment.clearDatabase();
});

after(async () => {
    await testEnvironment.cleanup();
});

test("a known channel can stream toDevice", async () => {
    await assertSucceeds(
        buttonDatabase().ref(`devices/${knownChannelSecret}/toDevice`).get(),
    );
});

test("an unknown channel cannot stream toDevice", async () => {
    await assertFails(
        buttonDatabase().ref(`devices/${unknownChannelSecret}/toDevice`).get(),
    );
});

test("a known channel can write a press event", async () => {
    await assertSucceeds(
        buttonDatabase()
            .ref(`devices/${knownChannelSecret}/fromDevice/events/1-1`)
            .set({ type: "press" }),
    );
});

test("a press event can be rewritten by a retried send", async () => {
    const eventReference = buttonDatabase()
        .ref(`devices/${knownChannelSecret}/fromDevice/events/1-1`);

    await assertSucceeds(eventReference.set({ type: "press" }));
    await assertSucceeds(eventReference.set({ type: "press" }));
});

test("an unknown channel cannot write a press event", async () => {
    await assertFails(
        buttonDatabase()
            .ref(`devices/${unknownChannelSecret}/fromDevice/events/1-1`)
            .set({ type: "press" }),
    );
});

test("an event type other than press is rejected", async () => {
    await assertFails(
        buttonDatabase()
            .ref(`devices/${knownChannelSecret}/fromDevice/events/1-1`)
            .set({ type: "hold" }),
    );
});

test("a press event with extra keys is rejected", async () => {
    await assertFails(
        buttonDatabase()
            .ref(`devices/${knownChannelSecret}/fromDevice/events/1-1`)
            .set({ type: "press", padding: "extra" }),
    );
});

test("a press event cannot be deleted by the button", async () => {
    const eventReference = buttonDatabase()
        .ref(`devices/${knownChannelSecret}/fromDevice/events/1-1`);
        
    await assertSucceeds(eventReference.set({ type: "press" }));
    await assertFails(eventReference.remove());
});

test("the device map is private", async () => {
    await assertFails(buttonDatabase().ref("deviceMap").get());
});

test("claim metadata is private", async () => {
    await assertFails(
        buttonDatabase().ref(`claims/${openClaimToken}/metadata`).get(),
    );
});

test("claims cannot be listed", async () => {
    await assertFails(buttonDatabase().ref("claims").get());
});

test("a claim request is accepted before expiry", async () => {
    await assertSucceeds(
        buttonDatabase()
            .ref(`claims/${openClaimToken}/request`)
            .set(validClaimRequest),
    );
});

test("a claim request is rejected after expiry", async () => {
    await assertFails(
        buttonDatabase()
            .ref(`claims/${expiredClaimToken}/request`)
            .set(validClaimRequest),
    );
});

test("a claim request can only be written once", async () => {
    const requestReference = buttonDatabase()
        .ref(`claims/${openClaimToken}/request`);

    await assertSucceeds(requestReference.set(validClaimRequest));
    await assertFails(requestReference.set(validClaimRequest));
});

test("a claim request without firmwareVersion is rejected", async () => {
    await assertFails(
        buttonDatabase()
            .ref(`claims/${openClaimToken}/request`)
            .set({ hardwareAddress: validClaimRequest.hardwareAddress }),
    );
});

test("a claim request with an invalid hardwareAddress is rejected",
    async () => {
        for (const invalidHardwareAddress of ["a/b/c", "A1B2C3D4E5F6", 12]) {
            await assertFails(
                buttonDatabase()
                    .ref(`claims/${openClaimToken}/request`)
                    .set({
                        ...validClaimRequest,
                        hardwareAddress: invalidHardwareAddress,
                    }),
            );
        }
    });

test("a claim request with an invalid firmwareVersion is rejected",
    async () => {
        for (const invalidFirmwareVersion of ["latest", "0.1.0.0", 1]) {
            await assertFails(
                buttonDatabase()
                    .ref(`claims/${openClaimToken}/request`)
                    .set({
                        ...validClaimRequest,
                        firmwareVersion: invalidFirmwareVersion,
                    }),
            );
        }
    });

test("a claim request with extra keys is rejected", async () => {
    await assertFails(
        buttonDatabase()
            .ref(`claims/${openClaimToken}/request`)
            .set({ ...validClaimRequest, padding: "extra" }),
    );
});

test("a claim response is readable with the token", async () => {
    await assertSucceeds(
        buttonDatabase().ref(`claims/${answeredClaimToken}/response`).get(),
    );
});

test("a claim can be acknowledged after the response", async () => {
    await assertSucceeds(
        buttonDatabase()
            .ref(`claims/${answeredClaimToken}/acknowledged`)
            .set(true),
    );
});

test("a claim cannot be acknowledged before the response", async () => {
    await assertFails(
        buttonDatabase().ref(`claims/${openClaimToken}/acknowledged`).set(true),
    );
});

test("a claim can only be acknowledged once", async () => {
    const acknowledgedReference = buttonDatabase()
        .ref(`claims/${answeredClaimToken}/acknowledged`);

    await assertSucceeds(acknowledgedReference.set(true));
    await assertFails(acknowledgedReference.set(true));
});

test("a claim acknowledgement other than true is rejected", async () => {
    await assertFails(
        buttonDatabase()
            .ref(`claims/${answeredClaimToken}/acknowledged`)
            .set("no"),
    );
});

test("the button cannot write server-only paths", async () => {
    const serverOnlyWrites = [
        () => buttonDatabase()
            .ref(`devices/${knownChannelSecret}/toDevice/calls`)
            .set({ call: { state: "open", windowEndsAt: 1 } }),
        () => buttonDatabase()
            .ref(`claims/${openClaimToken}/response`)
            .set({ channelSecret: knownChannelSecret }),
        () => buttonDatabase()
            .ref(`claims/${openClaimToken}/metadata/expiresAt`)
            .set(Date.now() + fifteenMinutesInMilliseconds),
        () => buttonDatabase()
            .ref(`deviceMap/${unknownChannelSecret}`)
            .set({
                householdIdentifier: "household",
                buttonIdentifier: "button",
            }),
    ];

    for (const serverOnlyWrite of serverOnlyWrites) {
        await assertFails(serverOnlyWrite());
    }
});
