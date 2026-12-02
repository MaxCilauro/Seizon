const SECONDS_PER_MINUTE = 60;
const SECONDS_PER_HOUR = 3600;

export const formatClockTime = (instant: Date, timezone: string): string =>
    new Intl.DateTimeFormat("en-GB", {
        hour: "2-digit",
        minute: "2-digit",
        hourCycle: "h23",
        timeZone: timezone,
    }).format(instant);

export const isValidTimezone = (timezone: string): boolean => {
    try {
        new Intl.DateTimeFormat("en-GB", { timeZone: timezone });

        return true;
    } catch {
        return false;
    }
};

export const formatDuration = (durationSeconds: number): string => {
    const hours = Math.floor(durationSeconds / SECONDS_PER_HOUR);
    const minutes = Math.floor(
        (durationSeconds % SECONDS_PER_HOUR) / SECONDS_PER_MINUTE,
    );
    const seconds = durationSeconds % SECONDS_PER_MINUTE;
    const parts: Array<[number, string]> = [
        [hours, "h"],
        [minutes, "min"],
        [seconds, "s"],
    ];
    const nonZeroParts = parts
        .filter(([value]) => value > 0)
        .map(([value, unit]) => `${value} ${unit}`);

    return nonZeroParts.length > 0 ? nonZeroParts.join(" ") : "0 s";
};
