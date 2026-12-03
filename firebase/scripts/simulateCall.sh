#!/usr/bin/env bash
# Plays the app (request / cancel) and the button (stream / press) for calls.
# Needs a claimed button; see simulateButtonClaim.sh and targetEnvironment.sh.
# Usage:
#   scripts/simulateCall.sh stream <channelSecret>
#   scripts/simulateCall.sh request [windowMinutes]
#   scripts/simulateCall.sh cancel <callIdentifier>
#   scripts/simulateCall.sh press <channelSecret> [eventIdentifier]
# request and cancel act as the admin in SEIZON_REFRESH_TOKEN.

set -euo pipefail

source "$(dirname "$0")/targetEnvironment.sh"

action="${1:-}"

case "${action}" in
stream)
    channelSecret="${2:?channelSecret is required}"
    echo "Streaming what the button sees (Ctrl-C to stop)"
    curl --silent --no-buffer --location \
        --header "Accept: text/event-stream" \
        "$(databaseUrl "devices/${channelSecret}/toDevice")"
    ;;

request)
    windowMinutes="${2:-15}"
    : "${SEIZON_REFRESH_TOKEN:?export SEIZON_REFRESH_TOKEN first}"
    signInAdmin
    householdIdentifier=$(ensureHouseholdIdentifier)
    response=$(
        callFunction requestPressNow \
            "{\"householdIdentifier\": \"${householdIdentifier}\", \"windowMinutes\": ${windowMinutes}}"
    )
    jq .result <<<"${response}"
    ;;

cancel)
    callIdentifier="${2:?callIdentifier is required}"
    : "${SEIZON_REFRESH_TOKEN:?export SEIZON_REFRESH_TOKEN first}"
    signInAdmin
    householdIdentifier=$(ensureHouseholdIdentifier)
    response=$(
        callFunction cancelCall \
            "{\"householdIdentifier\": \"${householdIdentifier}\", \"callIdentifier\": \"${callIdentifier}\"}"
    )
    jq .result <<<"${response}"
    ;;

press)
    channelSecret="${2:?channelSecret is required}"
    eventIdentifier="${3:-sim-$(date +%s)}"
    requestJson --request PUT \
        --data '{"type": "press"}' \
        "$(databaseUrl "devices/${channelSecret}/fromDevice/events/${eventIdentifier}")"
    echo
    echo "eventIdentifier: ${eventIdentifier}"
    ;;

*)
    sed -n '2,9p' "$0"
    exit 1
    ;;
esac
