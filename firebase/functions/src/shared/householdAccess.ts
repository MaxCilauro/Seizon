import type { DocumentSnapshot } from "firebase-admin/firestore";
import { HttpsError } from "firebase-functions/v2/https";
import type { CallableRequest } from "firebase-functions/v2/https";

export interface Household {
    name: string;
    timezone: string;
    adminUserIdentifiers: string[];
    defaultWindowMinutes: number;
    activeCallIdentifier?: string | null;
}

export const requireSignedInUser = (request: CallableRequest): string => {
    if (!request.auth) {
        throw new HttpsError("unauthenticated", "Sign in required.");
    }

    return request.auth.uid;
};

export const requireHouseholdAdmin = (
    householdSnapshot: DocumentSnapshot,
    userIdentifier: string,
): Household => {
    const household = householdSnapshot.data() as Household | undefined;

    if (!household?.adminUserIdentifiers.includes(userIdentifier)) {
        throw new HttpsError(
            "permission-denied",
            "Not an admin of this household.",
        );
    }

    return household;
};

export const requireNonEmptyString = (value: unknown, name: string): string => {
    if (typeof value !== "string" || value === "") {
        throw new HttpsError("invalid-argument", `${name} is required.`);
    }

    return value;
};
