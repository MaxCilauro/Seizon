#!/usr/bin/env bash
# Plays the app and the button through a full claim.
# Against the emulators, start them first, from firebase/:
#   DATABASE_URL=https://demo-seizon-default-rtdb.firebaseio.com \
#       firebase emulators:start --project demo-seizon
# Against the real project: export SEIZON_TARGET=production SEIZON_API_KEY=...
# Usage:
#   scripts/simulateButtonClaim.sh [hardwareAddress]
# See targetEnvironment.sh for reusing the same admin.

set -euo pipefail

source "$(dirname "$0")/targetEnvironment.sh"

hardwareAddress="${1:-a1b2c3d4e5f6}"

step() {
    printf '\n\033[1m%s\033[0m\n' "$1"
}

step "App: sign in anonymously"

signInAdmin

step "App: ensureHousehold"

householdIdentifier=$(ensureHouseholdIdentifier)
echo "householdIdentifier: ${householdIdentifier}"

step "App: createClaim"

claim=$(callFunction createClaim "{\"householdIdentifier\": \"${householdIdentifier}\"}")
claimToken=$(jq --raw-output .result.claimToken <<<"${claim}")
claimIdentifier=$(jq --raw-output .result.claimIdentifier <<<"${claim}")
echo "${claim}" | jq .result

step "Button: PUT /claims/{claimToken}/request"

requestJson --request PUT \
    --data "{\"hardwareAddress\": \"${hardwareAddress}\", \"firmwareVersion\": \"0.1.0\"}" \
    "$(databaseUrl "claims/${claimToken}/request")"
echo

step "Button: GET /claims/{claimToken}/response every 2 s, up to 30 s"

channelSecret="null"

for attempt in $(seq 1 15); do
    channelSecret=$(
        requestJson "$(databaseUrl "claims/${claimToken}/response")" |
            jq --raw-output '.channelSecret // "null"'
    )

    if [[ "${channelSecret}" != "null" ]]; then
        break
    fi

    echo "No response yet (attempt ${attempt})"
    sleep 2
done

if [[ "${channelSecret}" == "null" ]]; then
    echo "No response after 30 s: CLAIM_FAILED / 2"
    exit 1
fi

echo "channelSecret: ${channelSecret}"

step "Button: PUT /claims/{claimToken}/acknowledged"

requestJson --request PUT --data "true" \
    "$(databaseUrl "claims/${claimToken}/acknowledged")"
echo

step "App: wait for pendingClaims/${claimIdentifier} to become claimed"

for attempt in $(seq 1 10); do
    pendingClaim=$(
        readDocument "households/${householdIdentifier}/pendingClaims/${claimIdentifier}"
    )
    status=$(jq --raw-output .fields.status.stringValue <<<"${pendingClaim}")

    if [[ "${status}" != "waiting" ]]; then
        break
    fi

    sleep 1
done

echo "status: ${status}"
echo "buttonIdentifier: $(jq --raw-output '.fields.buttonIdentifier.stringValue // "-"' <<<"${pendingClaim}")"

step "Button: stream /devices/{channelSecret}/toDevice for 3 s"

curl --silent --max-time 3 --location \
    --header "Accept: text/event-stream" \
    "$(databaseUrl "devices/${channelSecret}/toDevice")" || true
echo
