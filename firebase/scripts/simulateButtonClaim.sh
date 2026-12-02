#!/usr/bin/env bash
# Plays the app and the button through a full claim against the emulators.
# Start them first, from firebase/:
#   DATABASE_URL=https://demo-seizon-default-rtdb.firebaseio.com \
#       firebase emulators:start --project demo-seizon
# Usage:
#   scripts/simulateButtonClaim.sh [hardwareAddress]
# Reuse the same admin (and household) across runs:
#   export SEIZON_ADMIN_TOKEN=<token printed by the first run>

set -euo pipefail

projectIdentifier="${SEIZON_PROJECT:-demo-seizon}"
hardwareAddress="${1:-a1b2c3d4e5f6}"
authenticationHost="http://127.0.0.1:9099"
functionsUrl="http://127.0.0.1:5001/${projectIdentifier}/europe-west1"
databaseHost="http://127.0.0.1:9000"
databaseNamespace="${projectIdentifier}-default-rtdb"
firestoreUrl="http://127.0.0.1:8080/v1/projects/${projectIdentifier}/databases/(default)/documents"

step() {
    printf '\n\033[1m%s\033[0m\n' "$1"
}

callFunction() {
    curl --silent --fail-with-body \
        --header "Authorization: Bearer ${adminToken}" \
        --header "Content-Type: application/json" \
        --data "{\"data\": $2}" \
        "${functionsUrl}/$1"
}

databaseUrl() {
    echo "${databaseHost}/$1.json?ns=${databaseNamespace}"
}

step "App: sign in anonymously"

if [[ -n "${SEIZON_ADMIN_TOKEN:-}" ]]; then
    adminToken="${SEIZON_ADMIN_TOKEN}"
    echo "Reusing SEIZON_ADMIN_TOKEN"
else
    adminToken=$(
        curl --silent --fail-with-body \
            --header "Content-Type: application/json" \
            --data '{"returnSecureToken": true}' \
            "${authenticationHost}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=emulator" |
            jq --raw-output .idToken
    )
    echo "To reuse this admin: export SEIZON_ADMIN_TOKEN=${adminToken}"
fi

step "App: ensureHousehold"

householdIdentifier=$(
    callFunction ensureHousehold '{"timezone": "Europe/Madrid"}' |
        jq --raw-output .result.householdIdentifier
)
echo "householdIdentifier: ${householdIdentifier}"

step "App: createClaim"

claim=$(callFunction createClaim "{\"householdIdentifier\": \"${householdIdentifier}\"}")
claimToken=$(jq --raw-output .result.claimToken <<<"${claim}")
claimIdentifier=$(jq --raw-output .result.claimIdentifier <<<"${claim}")
echo "${claim}" | jq .result

step "Button: PUT /claims/{claimToken}/request"

curl --silent --fail-with-body --request PUT \
    --data "{\"hardwareAddress\": \"${hardwareAddress}\", \"firmwareVersion\": \"0.1.0\"}" \
    "$(databaseUrl "claims/${claimToken}/request")"
echo

step "Button: GET /claims/{claimToken}/response every 2 s, up to 30 s"

channelSecret="null"

for attempt in $(seq 1 15); do
    channelSecret=$(
        curl --silent --fail-with-body \
            "$(databaseUrl "claims/${claimToken}/response")" |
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

echo "channelSecret received (${#channelSecret} characters)"

step "Button: PUT /claims/{claimToken}/acknowledged"

curl --silent --fail-with-body --request PUT --data "true" \
    "$(databaseUrl "claims/${claimToken}/acknowledged")"
echo

step "App: wait for pendingClaims/${claimIdentifier} to become claimed"

for attempt in $(seq 1 10); do
    pendingClaim=$(
        curl --silent --fail-with-body \
            --header "Authorization: Bearer owner" \
            "${firestoreUrl}/households/${householdIdentifier}/pendingClaims/${claimIdentifier}"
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
