export interface ClaimMetadata {
    householdIdentifier: string;
    claimIdentifier: string;
    expiresAt: number;
}

export const pendingClaimPath = (metadata: ClaimMetadata): string =>
    `households/${metadata.householdIdentifier}` +
    `/pendingClaims/${metadata.claimIdentifier}`;
