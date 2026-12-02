import { readFileSync } from "node:fs";
import { after, afterEach, before, beforeEach, test } from "node:test";
import {
    assertFails,
    assertSucceeds,
    initializeTestEnvironment,
} from "@firebase/rules-unit-testing";
import type { RulesTestEnvironment } from "@firebase/rules-unit-testing";

const adminUserIdentifier = "adminUser";
const strangerUserIdentifier = "strangerUser";
const householdIdentifier = "household";
const householdPath = `households/${householdIdentifier}`;
const householdSubcollectionNames = [
    "buttons",
    "calls",
    "presses",
    "pendingClaims",
];
const adminTokenPath =
    `users/${adminUserIdentifier}/notificationTokens/installation`;
const validNotificationToken = {
    token: "token",
    platform: "ios",
    appVersion: "0.1.0",
    updatedAt: new Date(),
};

let testEnvironment: RulesTestEnvironment;

const adminFirestore = () =>
    testEnvironment.authenticatedContext(adminUserIdentifier).firestore();
const strangerFirestore = () =>
    testEnvironment.authenticatedContext(strangerUserIdentifier).firestore();
const signedOutFirestore = () =>
    testEnvironment.unauthenticatedContext().firestore();

before(async () => {
    testEnvironment = await initializeTestEnvironment({
        projectId: "demo-seizon",
        firestore: {
            rules: readFileSync(
                new URL("../../firestore.rules", import.meta.url),
                "utf8",
            ),
        },
    });
});

beforeEach(async () => {
    await testEnvironment.withSecurityRulesDisabled(async (adminContext) => {
        const firestore = adminContext.firestore();

        await firestore.doc(householdPath).set({
            name: "My household",
            adminUserIdentifiers: [adminUserIdentifier],
        });

        for (const subcollectionName of householdSubcollectionNames) {
            await firestore
                .doc(`${householdPath}/${subcollectionName}/document`)
                .set({ createdAt: new Date() });
        }

        await firestore
            .doc(`${householdPath}/secrets/document`)
            .set({ createdAt: new Date() });
        await firestore
            .doc("buttonSecrets/button")
            .set({ channelSecret: "channelSecret", householdIdentifier });
        await firestore
            .doc("hardware/a1b2c3d4e5f6")
            .set({ householdIdentifier, buttonIdentifier: "button" });
        await firestore.doc(adminTokenPath).set(validNotificationToken);
    });
});

afterEach(async () => {
    await testEnvironment.clearFirestore();
});

after(async () => {
    await testEnvironment.cleanup();
});

test("an admin can read their household", async () => {
    await assertSucceeds(adminFirestore().doc(householdPath).get());
});

test("a stranger cannot read the household", async () => {
    await assertFails(strangerFirestore().doc(householdPath).get());
});

test("a signed-out user cannot read the household", async () => {
    await assertFails(signedOutFirestore().doc(householdPath).get());
});

test("an admin cannot write their household", async () => {
    await assertFails(
        adminFirestore().doc(householdPath).update({ name: "Renamed" }),
    );
});

test("an admin can read the household subcollections", async () => {
    for (const subcollectionName of householdSubcollectionNames) {
        await assertSucceeds(
            adminFirestore()
                .collection(`${householdPath}/${subcollectionName}`)
                .get(),
        );
    }
});

test("a stranger cannot read the household subcollections", async () => {
    for (const subcollectionName of householdSubcollectionNames) {
        await assertFails(
            strangerFirestore()
                .collection(`${householdPath}/${subcollectionName}`)
                .get(),
        );
    }
});

test("an admin cannot write the household subcollections", async () => {
    for (const subcollectionName of householdSubcollectionNames) {
        await assertFails(
            adminFirestore()
                .doc(`${householdPath}/${subcollectionName}/new`)
                .set({ createdAt: new Date() }),
        );
    }
});

test("an admin cannot read an unknown household subcollection", async () => {
    await assertFails(
        adminFirestore().doc(`${householdPath}/secrets/document`).get(),
    );
});

test("a subcollection of a missing household is not readable", async () => {
    await assertFails(
        adminFirestore().collection("households/missing/calls").get(),
    );
});

test("button secrets and hardware are private", async () => {
    await assertFails(adminFirestore().doc("buttonSecrets/button").get());
    await assertFails(adminFirestore().doc("hardware/a1b2c3d4e5f6").get());
});

test("a user can read and write their notification tokens", async () => {
    await assertSucceeds(adminFirestore().doc(adminTokenPath).get());
    await assertSucceeds(
        adminFirestore().doc(adminTokenPath).set(validNotificationToken),
    );
    await assertSucceeds(adminFirestore().doc(adminTokenPath).delete());
});

test("a user cannot touch another user's notification tokens", async () => {
    await assertFails(strangerFirestore().doc(adminTokenPath).get());
    await assertFails(
        strangerFirestore().doc(adminTokenPath).set(validNotificationToken),
    );
});

test("a signed-out user cannot touch notification tokens", async () => {
    await assertFails(signedOutFirestore().doc(adminTokenPath).get());
});
