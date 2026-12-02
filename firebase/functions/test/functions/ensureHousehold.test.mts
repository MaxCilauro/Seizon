import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { test } from "node:test";
import { ensureHousehold } from "../../lib/index.js";
import { firestore } from "../../lib/shared/firebaseAdmin.js";

const callEnsureHousehold = (
    userIdentifier: string | undefined,
    data: object,
) =>
    ensureHousehold.run({
        data,
        auth: userIdentifier ? { uid: userIdentifier } : undefined,
    } as never);

const newUserIdentifier = () => `user-${randomUUID()}`;

test("a new user gets a new household", async () => {
    const userIdentifier = newUserIdentifier();

    const { householdIdentifier } = await callEnsureHousehold(
        userIdentifier,
        { timezone: "Europe/Madrid" },
    );
    const household = await firestore
        .doc(`households/${householdIdentifier}`)
        .get();

    assert.equal(household.get("name"), "My household");
    assert.equal(household.get("timezone"), "Europe/Madrid");
    assert.deepEqual(household.get("adminUserIdentifiers"), [userIdentifier]);
    assert.equal(household.get("defaultWindowMinutes"), 15);
    assert.equal(household.get("activeCallIdentifier"), null);
    assert.equal(household.get("createdBy"), userIdentifier);
    assert.ok(household.get("createdAt"));
});

test("the same user gets the same household back", async () => {
    const userIdentifier = newUserIdentifier();

    const first = await callEnsureHousehold(
        userIdentifier,
        { timezone: "Europe/Madrid" },
    );
    const second = await callEnsureHousehold(
        userIdentifier,
        { timezone: "Asia/Tokyo" },
    );

    assert.equal(second.householdIdentifier, first.householdIdentifier);
});

test("different users get different households", async () => {
    const first = await callEnsureHousehold(
        newUserIdentifier(),
        { timezone: "Europe/Madrid" },
    );
    const second = await callEnsureHousehold(
        newUserIdentifier(),
        { timezone: "Europe/Madrid" },
    );

    assert.notEqual(second.householdIdentifier, first.householdIdentifier);
});

test("a signed-out caller is rejected", async () => {
    await assert.rejects(
        callEnsureHousehold(undefined, { timezone: "Europe/Madrid" }),
        { code: "unauthenticated" },
    );
});

test("an invalid timezone is rejected", async () => {
    for (const timezone of ["Mars/Olympus", "", 1]) {
        await assert.rejects(
            callEnsureHousehold(newUserIdentifier(), { timezone }),
            { code: "invalid-argument" },
        );
    }
});
