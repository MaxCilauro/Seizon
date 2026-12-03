import assert from "node:assert/strict";
import { test } from "node:test";
import { isValidTimezone } from "../../lib/shared/timezones.js";

test("IANA timezones are valid", () => {
    assert.equal(isValidTimezone("Europe/Madrid"), true);
    assert.equal(isValidTimezone("UTC"), true);
});

test("unknown timezones are invalid", () => {
    assert.equal(isValidTimezone("Mars/Olympus"), false);
    assert.equal(isValidTimezone(""), false);
});
