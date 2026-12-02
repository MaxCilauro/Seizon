import assert from "node:assert/strict";
import { test } from "node:test";
import {
    formatClockTime,
    formatDuration,
    isValidTimezone,
} from "../../lib/shared/timeFormatting.js";

test("clock time is shown in the household timezone", () => {
    const instant = new Date("2026-12-02T13:23:00Z");

    assert.equal(formatClockTime(instant, "Europe/Madrid"), "14:23");
    assert.equal(formatClockTime(instant, "America/New_York"), "08:23");
});

test("clock time uses 24 hours with a leading zero", () => {
    const instant = new Date("2026-12-02T23:05:00Z");

    assert.equal(formatClockTime(instant, "Europe/Madrid"), "00:05");
});

test("durations leave out zero parts", () => {
    assert.equal(formatDuration(45), "45 s");
    assert.equal(formatDuration(130), "2 min 10 s");
    assert.equal(formatDuration(120), "2 min");
    assert.equal(formatDuration(3900), "1 h 5 min");
    assert.equal(formatDuration(3665), "1 h 1 min 5 s");
});

test("a zero duration is shown as 0 s", () => {
    assert.equal(formatDuration(0), "0 s");
});

test("IANA timezones are valid", () => {
    assert.equal(isValidTimezone("Europe/Madrid"), true);
    assert.equal(isValidTimezone("UTC"), true);
});

test("unknown timezones are invalid", () => {
    assert.equal(isValidTimezone("Mars/Olympus"), false);
    assert.equal(isValidTimezone(""), false);
});
