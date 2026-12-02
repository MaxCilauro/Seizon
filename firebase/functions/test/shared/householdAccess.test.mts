import assert from "node:assert/strict";
import { test } from "node:test";
import {
    requireHouseholdAdmin,
    requireSignedInUser,
} from "../../lib/shared/householdAccess.js";

const householdSnapshot = (data: object | undefined) =>
    ({ data: () => data }) as never;

const household = {
    name: "My household",
    timezone: "Europe/Madrid",
    adminUserIdentifiers: ["adminUser"],
    defaultWindowMinutes: 15,
};

test("a signed-in caller returns their user identifier", () => {
    const request = { auth: { uid: "adminUser" } } as never;

    assert.equal(requireSignedInUser(request), "adminUser");
});

test("a signed-out caller is rejected as unauthenticated", () => {
    const request = { auth: undefined } as never;

    assert.throws(
        () => requireSignedInUser(request),
        { code: "unauthenticated" },
    );
});

test("an admin gets the household back", () => {
    assert.deepEqual(
        requireHouseholdAdmin(householdSnapshot(household), "adminUser"),
        household,
    );
});

test("a stranger is rejected as permission denied", () => {
    assert.throws(
        () => requireHouseholdAdmin(householdSnapshot(household), "stranger"),
        { code: "permission-denied" },
    );
});

test("a missing household is rejected as permission denied", () => {
    assert.throws(
        () => requireHouseholdAdmin(householdSnapshot(undefined), "adminUser"),
        { code: "permission-denied" },
    );
});
