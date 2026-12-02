import { onValueCreated } from "firebase-functions/v2/database";
import type { ClaimMetadata } from "../shared/claimMetadata";
import { pendingClaimPath } from "../shared/claimMetadata";
import { firestore, realtimeDatabase } from "../shared/firebaseAdmin";
import { databaseTriggerRegion } from "../shared/globalOptions";

export const onClaimAck = onValueCreated(
    {
        ref: "/claims/{claimToken}/acknowledged",
        region: databaseTriggerRegion,
    },
    async (event) => {
        const claimReference = realtimeDatabase.ref(
            `claims/${event.params.claimToken}`,
        );
        const claim = await claimReference.get();
        const metadata = claim.child("metadata").val() as ClaimMetadata;
        const channelSecret: string = claim
            .child("response/channelSecret")
            .val();
        const device = await realtimeDatabase
            .ref(`deviceMap/${channelSecret}`)
            .get();

        await firestore.doc(pendingClaimPath(metadata)).update({
            status: "claimed",
            buttonIdentifier: device.child("buttonIdentifier").val(),
        });
        await claimReference.remove();
    },
);
