import { setGlobalOptions } from "firebase-functions/v2";

const REGION = "europe-west1";

setGlobalOptions({ region: REGION });

// The functions emulator only fires database triggers in us-central1.
export const databaseTriggerRegion =
    process.env.FUNCTIONS_EMULATOR === "true" ? "us-central1" : REGION;
