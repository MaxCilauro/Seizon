#!/usr/bin/env bash
# Plays the app (request / cancel) and the button (stream) for calls.
# Needs the emulators running and a claimed button; see simulateButtonClaim.sh.
# Usage:
#   scripts/simulateCall.sh stream <channelSecret>
#   scripts/simulateCall.sh request [windowMinutes]
#   scripts/simulateCall.sh cancel <callIdentifier>
# request and cancel act as SEIZON_ADMIN_TOKEN (printed by simulateButtonClaim.sh).

set -euo pipefail

projectIdentifier="${SEIZON_PROJECT:-demo-seizon}"
functionsUrl="http://127.0.0.1:5001/${projectIdentifier}/europe-west1"
databaseHost="http://127.0.0.1:9000"
databaseNamespace="${projectIdentifier}-default-rtdb"
action="${1:-}"

callFunction() {
    curl --silent --fail-with-body \
        --header "Authorization: Bearer ${SEIZON_ADMIN_TOKEN:?export SEIZON_ADMIN_TOKEN first}" \
        --header "Content-Type: application/json" \
        --data "{\"data\": $2}" \
        "${functionsUrl}/$1"
}

householdIdentifier() {
    callFunction ensureHousehold '{"timezone": "Europe/Madrid"}' |
        jq --raw-output .result.householdIdentifier
}

case "${action}" in
stream)
    channelSecret="${2:?channelSecret is required}"
    echo "Streaming what the button sees (Ctrl-C to stop)"
    curl --silent --no-buffer --location \
        --header "Accept: text/event-stream" \
        "${databaseHost}/devices/${channelSecret}/toDevice.json?ns=${databaseNamespace}"
    ;;

request)
    windowMinutes="${2:-15}"
    callFunction requestPressNow \
        "{\"householdIdentifier\": \"$(householdIdentifier)\", \"windowMinutes\": ${windowMinutes}}" |
        jq '.result // .'
    ;;

cancel)
    callIdentifier="${2:?callIdentifier is required}"
    callFunction cancelCall \
        "{\"householdIdentifier\": \"$(householdIdentifier)\", \"callIdentifier\": \"${callIdentifier}\"}" |
        jq '.result // .'
    ;;

*)
    sed -n '2,8p' "$0"
    exit 1
    ;;
esac
