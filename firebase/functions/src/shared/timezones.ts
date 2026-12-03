export const isValidTimezone = (timezone: string): boolean => {
    try {
        new Intl.DateTimeFormat("en-GB", { timeZone: timezone });

        return true;
    } catch {
        return false;
    }
};
