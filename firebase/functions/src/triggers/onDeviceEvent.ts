import { Timestamp } from "firebase-admin/firestore";
import type {
    DocumentReference,
    Transaction,
} from "firebase-admin/firestore";
import { logger } from "firebase-functions/v2";
import { onValueCreated } from "firebase-functions/v2/database";
import { expireCall, writeButtonCall } from "../calls/callLifecycle";
import type { Call } from "../calls/callTiming";
import { classifyPress } from "../calls/pressClassification";
import type { PressClassification } from "../calls/pressClassification";
import { firestore, realtimeDatabase } from "../shared/firebaseAdmin";
import { databaseTriggerRegion } from "../shared/globalOptions";
import type { Household } from "../shared/householdAccess";

interface DeviceMapEntry {
    householdIdentifier: string;
    buttonIdentifier: string;
}

interface ActiveCall {
    identifier: string;
    reference: DocumentReference;
    call: Call;
}

interface ClassifiedPress {
    pressIdentifier: string;
    classification: PressClassification;
    closedCall: ActiveCall | null;
}

const readActiveCall = async (
    transaction: Transaction,
    householdReference: DocumentReference,
    household: Household,
): Promise<ActiveCall | null> => {
    const identifier = household.activeCallIdentifier;

    if (!identifier) {
        return null;
    }

    const reference = householdReference.collection("calls").doc(identifier);
    const snapshot = await transaction.get(reference);

    return {
        identifier,
        reference,
        call: snapshot.data() as Call,
    };
};

const recordPress = (
    deviceMapEntry: DeviceMapEntry,
    eventIdentifier: string,
    receivedAt: Timestamp,
): Promise<ClassifiedPress | null> =>
    firestore.runTransaction(async (transaction) => {
        const { householdIdentifier, buttonIdentifier } = deviceMapEntry;
        const householdReference = firestore.doc(
            `households/${householdIdentifier}`,
        );
        const pressIdentifier = `${buttonIdentifier}_${eventIdentifier}`;
        const pressReference = householdReference
            .collection("presses")
            .doc(pressIdentifier);
        const existingPress = await transaction.get(pressReference);

        if (existingPress.exists) {
            return null;
        }

        const household = (await transaction.get(householdReference))
            .data() as Household;
        const activeCall = await readActiveCall(
            transaction,
            householdReference,
            household,
        );
        const classification = classifyPress(activeCall?.call, receivedAt);
        const answersCall = classification.kind === "duringCall";
        const closesCall = answersCall || classification.expiresActiveCall;

        if (activeCall && closesCall) {
            if (answersCall) {
                transaction.update(activeCall.reference, {
                    status: "answered",
                    answeredAt: receivedAt,
                    responseSeconds: classification.responseSeconds,
                });
            } else {
                expireCall(transaction, activeCall.reference, activeCall.call);
            }

            transaction.update(householdReference, {
                activeCallIdentifier: null,
            });
        }

        transaction.create(pressReference, {
            receivedAt,
            buttonIdentifier,
            kind: classification.kind,
            callIdentifier: answersCall ? activeCall?.identifier : null,
        });

        return {
            pressIdentifier,
            classification,
            closedCall: closesCall ? activeCall : null,
        };
    });

export const onDeviceEvent = onValueCreated(
    {
        ref: "/devices/{channelSecret}/fromDevice/events/{eventIdentifier}",
        region: databaseTriggerRegion,
    },
    async (event) => {
        const { channelSecret, eventIdentifier } = event.params;
        const eventReference = realtimeDatabase.ref(
            `devices/${channelSecret}/fromDevice/events/${eventIdentifier}`,
        );
        const deviceMapSnapshot = await realtimeDatabase
            .ref(`deviceMap/${channelSecret}`)
            .get();
        const deviceMapEntry = deviceMapSnapshot.val() as
            DeviceMapEntry | null;

        if (event.data.child("type").val() !== "press" || !deviceMapEntry) {
            await eventReference.remove();

            return;
        }

        const classifiedPress = await recordPress(
            deviceMapEntry,
            eventIdentifier,
            Timestamp.fromDate(new Date(event.time)),
        );

        const closedCall = classifiedPress?.closedCall;

        if (closedCall) {
            await writeButtonCall(
                channelSecret,
                closedCall.identifier,
                "closed",
                closedCall.call.windowEndsAt,
            );
        }

        if (classifiedPress) {
            logger.info("Press recorded.", {
                householdIdentifier: deviceMapEntry.householdIdentifier,
                pressIdentifier: classifiedPress.pressIdentifier,
                kind: classifiedPress.classification.kind,
            });
        }

        await eventReference.remove();
    },
);
