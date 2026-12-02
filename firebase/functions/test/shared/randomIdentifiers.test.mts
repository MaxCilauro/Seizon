import assert from "node:assert/strict";
import { test } from "node:test";
import {
    createCallIdentifier,
    createSecretToken,
} from "../../lib/shared/randomIdentifiers.js";

test("a secret token is 22 base64url characters", () => {
    assert.match(createSecretToken(), /^[A-Za-z0-9_-]{22}$/);
});

test("secret tokens are different every time", () => {
    assert.notEqual(createSecretToken(), createSecretToken());
});

test("a call identifier is 10 lowercase letters or digits", () => {
    assert.match(createCallIdentifier(), /^[a-z0-9]{10}$/);
});

test("call identifiers are different every time", () => {
    assert.notEqual(createCallIdentifier(), createCallIdentifier());
});
