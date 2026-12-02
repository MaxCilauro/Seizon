import { Timestamp } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import type { ClaimMetadata } from "../shared/claimMetadata";
import { pendingClaimPath } from "../shared/claimMetadata";
import { firestore, realtimeDatabase } from "../shared/firebaseAdmin";
import {
    requireHouseholdAdmin,
    requireSignedInUser,
} from "../shared/householdAccess";
import { createSecretToken } from "../shared/randomIdentifiers";

const CLAIM_LIFETIME_MILLISECONDS = 15 * 60 * 1000;

interface CreateClaimInput {
    householdIdentifier: string;
}

const deleteOlderClaims = async (householdIdentifier: string) => {
    const olderClaims = await realtimeDatabase
        .ref("claims")
        .orderByChild("metadata/householdIdentifier")
        .equalTo(householdIdentifier)
        .get();
    const realtimeDatabaseDeletions: Record<string, null> = {};
    const firestoreBatch = firestore.batch();

    olderClaims.forEach((claim) => {
        const metadata = claim.child("metadata").val() as ClaimMetadata;

        realtimeDatabaseDeletions[`claims/${claim.key}`] = null;
        firestoreBatch.delete(firestore.doc(pendingClaimPath(metadata)));
    });

    await realtimeDatabase.ref().update(realtimeDatabaseDeletions);
    await firestoreBatch.commit();
};

export const createClaim = onCall<CreateClaimInput>(async (request) => {
    const userIdentifier = requireSignedInUser(request);
    const householdIdentifier = request.data?.householdIdentifier;

    if (typeof householdIdentifier !== "string" || householdIdentifier === "") {
        throw new HttpsError(
            "invalid-argument",
            "householdIdentifier is required.",
        );
    }

    const householdReference = firestore.doc(
        `households/${householdIdentifier}`,
    );

    requireHouseholdAdmin(await householdReference.get(), userIdentifier);

    await deleteOlderClaims(householdIdentifier);

    const claimToken = createSecretToken();
    const pendingClaimReference = householdReference
        .collection("pendingClaims")
        .doc();
    const claimIdentifier = pendingClaimReference.id;
    const expiresAt = Date.now() + CLAIM_LIFETIME_MILLISECONDS;
    const metadata: ClaimMetadata = {
        householdIdentifier,
        claimIdentifier,
        expiresAt,
    };

    await realtimeDatabase.ref(`claims/${claimToken}/metadata`).set(metadata);
    await pendingClaimReference.set({
        status: "waiting",
        expiresAt: Timestamp.fromMillis(expiresAt),
    });

    return {
        claimToken,
        claimIdentifier,
        expiresAt,
    };
});
