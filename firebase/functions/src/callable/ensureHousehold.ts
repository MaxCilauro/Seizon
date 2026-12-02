import { FieldValue } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { firestore } from "../shared/firebaseAdmin";
import { requireSignedInUser } from "../shared/householdAccess";
import { isValidTimezone } from "../shared/timeFormatting";

const HOUSEHOLD_NAME = "My household";
const DEFAULT_WINDOW_MINUTES = 15;

interface EnsureHouseholdInput {
    timezone: string;
}

export const ensureHousehold = onCall<EnsureHouseholdInput>(async (request) => {
    const userIdentifier = requireSignedInUser(request);
    const timezone = request.data?.timezone;

    if (typeof timezone !== "string" || !isValidTimezone(timezone)) {
        throw new HttpsError(
            "invalid-argument",
            "timezone must be an IANA timezone.",
        );
    }

    const households = firestore.collection("households");
    const existingHouseholdQuery = households
        .where("adminUserIdentifiers", "array-contains", userIdentifier)
        .limit(1);

    const householdIdentifier = await firestore.runTransaction(
        async (transaction) => {
            const existingHouseholds = await transaction.get(
                existingHouseholdQuery,
            );

            if (!existingHouseholds.empty) {
                return existingHouseholds.docs[0].id;
            }

            const householdReference = households.doc();

            transaction.create(householdReference, {
                name: HOUSEHOLD_NAME,
                timezone,
                adminUserIdentifiers: [userIdentifier],
                defaultWindowMinutes: DEFAULT_WINDOW_MINUTES,
                activeCallIdentifier: null,
                createdAt: FieldValue.serverTimestamp(),
                createdBy: userIdentifier,
            });

            return householdReference.id;
        },
    );

    return { householdIdentifier };
});
