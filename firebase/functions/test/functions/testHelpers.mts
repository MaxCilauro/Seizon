import { randomBytes, randomUUID } from "node:crypto";
import { after } from "node:test";
import {
    createClaim,
    ensureHousehold,
    onClaimAck,
    onClaimRequest,
} from "../../lib/index.js";
import { realtimeDatabase } from "../../lib/shared/firebaseAdmin.js";

export interface ClaimResult {
    claimToken: string;
    claimIdentifier: string;
    expiresAt: number;
}

export const callAsUser = (
    callable: { run: (request: never) => unknown },
    userIdentifier: string | undefined,
    data: object,
) =>
    callable.run({
        data,
        auth: userIdentifier ? { uid: userIdentifier } : undefined,
    } as never);

export const newHousehold = async () => {
    const userIdentifier = `user-${randomUUID()}`;
    const { householdIdentifier } = await callAsUser(
        ensureHousehold,
        userIdentifier,
        { timezone: "Europe/Madrid" },
    ) as { householdIdentifier: string };

    return { userIdentifier, householdIdentifier };
};

export const newClaim = (userIdentifier: string, householdIdentifier: string) =>
    callAsUser(
        createClaim,
        userIdentifier,
        { householdIdentifier },
    ) as Promise<ClaimResult>;

after(() => realtimeDatabase.goOffline());

export const newHardwareAddress = () => randomBytes(6).toString("hex");

export const runDatabaseTrigger = async (
    trigger: { run: (event: never) => unknown },
    path: string,
    params: Record<string, string>,
    time = new Date(),
) => {
    const snapshot = await realtimeDatabase.ref(path).get();

    await trigger.run({
        params,
        data: snapshot,
        time: time.toISOString(),
    } as never);
};

export const runClaimTrigger = (
    trigger: { run: (event: never) => unknown },
    claimToken: string,
    childName: string,
) =>
    runDatabaseTrigger(
        trigger,
        `claims/${claimToken}/${childName}`,
        { claimToken },
    );

export const playButtonClaim = async (
    claimToken: string,
    hardwareAddress: string,
) => {
    await realtimeDatabase
        .ref(`claims/${claimToken}/request`)
        .set({ hardwareAddress, firmwareVersion: "0.1.0" });
    await runClaimTrigger(onClaimRequest, claimToken, "request");

    const response = await realtimeDatabase
        .ref(`claims/${claimToken}/response/channelSecret`)
        .get();

    await realtimeDatabase.ref(`claims/${claimToken}/acknowledged`).set(true);
    await runClaimTrigger(onClaimAck, claimToken, "acknowledged");

    return response.val() as string;
};

export const claimHardware = async (
    userIdentifier: string,
    householdIdentifier: string,
    hardwareAddress: string,
) => {
    const claim = await newClaim(userIdentifier, householdIdentifier);
    const channelSecret = await playButtonClaim(
        claim.claimToken,
        hardwareAddress,
    );
    const deviceMapEntry = await realtimeDatabase
        .ref(`deviceMap/${channelSecret}`)
        .get();

    return {
        channelSecret,
        buttonIdentifier: deviceMapEntry.child("buttonIdentifier").val() as
            string,
    };
};

export const newHouseholdWithButton = async () => {
    const { userIdentifier, householdIdentifier } = await newHousehold();
    const { channelSecret } = await claimHardware(
        userIdentifier,
        householdIdentifier,
        newHardwareAddress(),
    );

    return {
        userIdentifier,
        householdIdentifier,
        channelSecret,
    };
};
