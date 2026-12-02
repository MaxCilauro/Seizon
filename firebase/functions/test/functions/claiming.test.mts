import assert from "node:assert/strict";
import { randomBytes, randomUUID } from "node:crypto";
import { after, test } from "node:test";
import {
    createClaim,
    ensureHousehold,
    onClaimAck,
    onClaimRequest,
} from "../../lib/index.js";
import { firestore, realtimeDatabase } from "../../lib/shared/firebaseAdmin.js";

interface ClaimResult {
    claimToken: string;
    claimIdentifier: string;
    expiresAt: number;
}

const callAsUser = (
    callable: { run: (request: never) => unknown },
    userIdentifier: string | undefined,
    data: object,
) =>
    callable.run({
        data,
        auth: userIdentifier ? { uid: userIdentifier } : undefined,
    } as never);

const newHousehold = async () => {
    const userIdentifier = `user-${randomUUID()}`;
    const { householdIdentifier } = await callAsUser(
        ensureHousehold,
        userIdentifier,
        { timezone: "Europe/Madrid" },
    ) as { householdIdentifier: string };

    return { userIdentifier, householdIdentifier };
};

const newClaim = (userIdentifier: string, householdIdentifier: string) =>
    callAsUser(
        createClaim,
        userIdentifier,
        { householdIdentifier },
    ) as Promise<ClaimResult>;

after(() => realtimeDatabase.goOffline());

const newHardwareAddress = () => randomBytes(6).toString("hex");

const runTrigger = async (
    trigger: { run: (event: never) => unknown },
    claimToken: string,
    childName: string,
) => {
    const snapshot = await realtimeDatabase
        .ref(`claims/${claimToken}/${childName}`)
        .get();

    await trigger.run({
        params: { claimToken },
        data: snapshot,
        time: new Date().toISOString(),
    } as never);
};

const playButtonClaim = async (claimToken: string, hardwareAddress: string) => {
    await realtimeDatabase
        .ref(`claims/${claimToken}/request`)
        .set({ hardwareAddress, firmwareVersion: "0.1.0" });
    await runTrigger(onClaimRequest, claimToken, "request");

    const response = await realtimeDatabase
        .ref(`claims/${claimToken}/response/channelSecret`)
        .get();

    await realtimeDatabase.ref(`claims/${claimToken}/acknowledged`).set(true);
    await runTrigger(onClaimAck, claimToken, "acknowledged");

    return response.val() as string;
};

const pendingClaim = (householdIdentifier: string, claimIdentifier: string) =>
    firestore
        .doc(
            `households/${householdIdentifier}` +
            `/pendingClaims/${claimIdentifier}`,
        )
        .get();

test("createClaim writes the claim metadata and a waiting pending claim",
    async () => {
        const { userIdentifier, householdIdentifier } = await newHousehold();
        const requestedAt = Date.now();

        const claim = await newClaim(userIdentifier, householdIdentifier);
        const metadata = await realtimeDatabase
            .ref(`claims/${claim.claimToken}/metadata`)
            .get();
        const pending = await pendingClaim(
            householdIdentifier,
            claim.claimIdentifier,
        );

        assert.match(claim.claimToken, /^[A-Za-z0-9_-]{22}$/);
        assert.ok(claim.expiresAt >= requestedAt + 15 * 60 * 1000);
        assert.deepEqual(metadata.val(), {
            householdIdentifier,
            claimIdentifier: claim.claimIdentifier,
            expiresAt: claim.expiresAt,
        });
        assert.equal(pending.get("status"), "waiting");
        assert.equal(pending.get("expiresAt").toMillis(), claim.expiresAt);
    });

test("createClaim deletes the household's older claims", async () => {
    const { userIdentifier, householdIdentifier } = await newHousehold();

    const older = await newClaim(userIdentifier, householdIdentifier);
    const newer = await newClaim(userIdentifier, householdIdentifier);
    const olderNode = await realtimeDatabase
        .ref(`claims/${older.claimToken}`)
        .get();
    const newerNode = await realtimeDatabase
        .ref(`claims/${newer.claimToken}`)
        .get();
    const olderPending = await pendingClaim(
        householdIdentifier,
        older.claimIdentifier,
    );

    assert.equal(olderNode.exists(), false);
    assert.equal(olderPending.exists, false);
    assert.equal(newerNode.exists(), true);
});

test("createClaim rejects signed-out callers and non-admins", async () => {
    const { householdIdentifier } = await newHousehold();

    await assert.rejects(
        newClaim(undefined as never, householdIdentifier),
        { code: "unauthenticated" },
    );
    await assert.rejects(
        newClaim(`user-${randomUUID()}`, householdIdentifier),
        { code: "permission-denied" },
    );
    await assert.rejects(
        newClaim(`user-${randomUUID()}`, ""),
        { code: "invalid-argument" },
    );
});

test("a full claim creates the button and its channel", async () => {
    const { userIdentifier, householdIdentifier } = await newHousehold();
    const hardwareAddress = newHardwareAddress();
    const claim = await newClaim(userIdentifier, householdIdentifier);

    const channelSecret = await playButtonClaim(
        claim.claimToken,
        hardwareAddress,
    );
    const pending = await pendingClaim(
        householdIdentifier,
        claim.claimIdentifier,
    );
    const buttonIdentifier: string = pending.get("buttonIdentifier");
    const button = await firestore
        .doc(`households/${householdIdentifier}/buttons/${buttonIdentifier}`)
        .get();
    const buttonSecret = await firestore
        .doc(`buttonSecrets/${buttonIdentifier}`)
        .get();
    const hardware = await firestore.doc(`hardware/${hardwareAddress}`).get();
    const deviceMapEntry = await realtimeDatabase
        .ref(`deviceMap/${channelSecret}`)
        .get();
    const claimNode = await realtimeDatabase
        .ref(`claims/${claim.claimToken}`)
        .get();

    assert.match(channelSecret, /^[A-Za-z0-9_-]{22}$/);
    assert.equal(pending.get("status"), "claimed");
    assert.equal(button.get("hardwareAddress"), hardwareAddress);
    assert.equal(button.get("firmwareVersion"), "0.1.0");
    assert.equal(button.get("removed"), false);
    assert.ok(button.get("createdAt"));
    assert.deepEqual(buttonSecret.data(), {
        channelSecret,
        hardwareAddress,
        householdIdentifier,
    });
    assert.deepEqual(hardware.data(), {
        householdIdentifier,
        buttonIdentifier,
    });
    assert.deepEqual(deviceMapEntry.val(), {
        householdIdentifier,
        buttonIdentifier,
    });
    assert.equal(claimNode.exists(), false);
});

test("an expired claim fails without a response", async () => {
    const { userIdentifier, householdIdentifier } = await newHousehold();
    const claim = await newClaim(userIdentifier, householdIdentifier);

    await realtimeDatabase
        .ref(`claims/${claim.claimToken}/metadata/expiresAt`)
        .set(Date.now() - 1000);
    await realtimeDatabase
        .ref(`claims/${claim.claimToken}/request`)
        .set({
            hardwareAddress: newHardwareAddress(),
            firmwareVersion: "0.1.0",
        });
    await runTrigger(onClaimRequest, claim.claimToken, "request");

    const pending = await pendingClaim(
        householdIdentifier,
        claim.claimIdentifier,
    );
    const response = await realtimeDatabase
        .ref(`claims/${claim.claimToken}/response`)
        .get();

    assert.equal(pending.get("status"), "failed");
    assert.equal(pending.get("error"), "expired");
    assert.equal(response.exists(), false);
});

test("the same hardware re-added keeps its button identifier", async () => {
    const { userIdentifier, householdIdentifier } = await newHousehold();
    const hardwareAddress = newHardwareAddress();
    const firstClaim = await newClaim(userIdentifier, householdIdentifier);
    const firstChannelSecret = await playButtonClaim(
        firstClaim.claimToken,
        hardwareAddress,
    );
    const secondClaim = await newClaim(userIdentifier, householdIdentifier);

    const secondChannelSecret = await playButtonClaim(
        secondClaim.claimToken,
        hardwareAddress,
    );
    const firstPending = await pendingClaim(
        householdIdentifier,
        firstClaim.claimIdentifier,
    );
    const secondPending = await pendingClaim(
        householdIdentifier,
        secondClaim.claimIdentifier,
    );
    const oldDeviceMapEntry = await realtimeDatabase
        .ref(`deviceMap/${firstChannelSecret}`)
        .get();
    const newDeviceMapEntry = await realtimeDatabase
        .ref(`deviceMap/${secondChannelSecret}`)
        .get();
    const buttons = await firestore
        .collection(`households/${householdIdentifier}/buttons`)
        .get();

    assert.equal(
        secondPending.get("buttonIdentifier"),
        firstPending.get("buttonIdentifier"),
    );
    assert.notEqual(secondChannelSecret, firstChannelSecret);
    assert.equal(oldDeviceMapEntry.exists(), false);
    assert.equal(newDeviceMapEntry.exists(), true);
    assert.equal(buttons.size, 1);
});
