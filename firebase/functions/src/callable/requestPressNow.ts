import { Timestamp } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import {
    expireCall,
    requireCurrentButton,
    writeButtonCall,
} from "../calls/callLifecycle";
import type { Call } from "../calls/callTiming";
import { isPastAnswerDeadline } from "../calls/callTiming";
import { firestore } from "../shared/firebaseAdmin";
import {
    requireHouseholdAdmin,
    requireNonEmptyString,
    requireSignedInUser,
} from "../shared/householdAccess";
import { createCallIdentifier } from "../shared/randomIdentifiers";

const MINIMUM_WINDOW_MINUTES = 1;
const MAXIMUM_WINDOW_MINUTES = 240;
const MILLISECONDS_PER_MINUTE = 60 * 1000;

interface RequestPressNowInput {
    householdIdentifier: string;
    windowMinutes: number;
}

const isValidWindowMinutes = (windowMinutes: unknown) =>
    Number.isInteger(windowMinutes) &&
    (windowMinutes as number) >= MINIMUM_WINDOW_MINUTES &&
    (windowMinutes as number) <= MAXIMUM_WINDOW_MINUTES;

export const requestPressNow = onCall<RequestPressNowInput>(
    async (request) => {
        const userIdentifier = requireSignedInUser(request);
        const householdIdentifier = requireNonEmptyString(
            request.data?.householdIdentifier,
            "householdIdentifier",
        );
        const windowMinutes = request.data?.windowMinutes;

        if (!isValidWindowMinutes(windowMinutes)) {
            throw new HttpsError(
                "invalid-argument",
                "windowMinutes must be an integer from 1 to 240.",
            );
        }

        const householdReference = firestore.doc(
            `households/${householdIdentifier}`,
        );

        const { callIdentifier, channelSecret, windowEndsAt } =
            await firestore.runTransaction(async (transaction) => {
                const household = requireHouseholdAdmin(
                    await transaction.get(householdReference),
                    userIdentifier,
                );
                const currentButton = await requireCurrentButton(
                    transaction,
                    householdIdentifier,
                );
                const requestedAt = Timestamp.now();
                const { activeCallIdentifier } = household;

                if (activeCallIdentifier) {
                    const activeCallReference = householdReference
                        .collection("calls")
                        .doc(activeCallIdentifier);
                    const activeCallSnapshot = await transaction.get(
                        activeCallReference,
                    );
                    const activeCall = activeCallSnapshot.data() as Call;

                    if (activeCall.status === "ringing") {
                        if (!isPastAnswerDeadline(activeCall, requestedAt)) {
                            throw new HttpsError(
                                "failed-precondition",
                                "A call is already ringing.",
                            );
                        }

                        expireCall(
                            transaction,
                            activeCallReference,
                            activeCall,
                        );
                    }
                }

                const newCallIdentifier = createCallIdentifier();
                const newCall: Call = {
                    requestedAt,
                    windowMinutes: windowMinutes as number,
                    windowEndsAt: Timestamp.fromMillis(
                        requestedAt.toMillis() +
                        (windowMinutes as number) * MILLISECONDS_PER_MINUTE,
                    ),
                    status: "ringing",
                };

                transaction.create(
                    householdReference
                        .collection("calls")
                        .doc(newCallIdentifier),
                    newCall,
                );
                transaction.update(householdReference, {
                    activeCallIdentifier: newCallIdentifier,
                });

                return {
                    callIdentifier: newCallIdentifier,
                    channelSecret: currentButton.channelSecret,
                    windowEndsAt: newCall.windowEndsAt,
                };
            });

        await writeButtonCall(
            channelSecret,
            callIdentifier,
            "open",
            windowEndsAt,
        );

        return { callIdentifier };
    },
);
