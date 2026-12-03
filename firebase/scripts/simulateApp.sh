#!/usr/bin/env bash
# Plays only the app, for testing a real button.
# Usage:
#   scripts/simulateApp.sh claim
#     Creates a claim token to write to the button over Bluetooth
#     (claimToken characteristic, §5.3), then waits until the claim
#     is claimed, failed or expired (15 min).
# Usually run with SEIZON_TARGET=production; see targetEnvironment.sh.

set -euo pipefail

source "$(dirname "$0")/targetEnvironment.sh"

action="${1:-}"

case "${action}" in
claim)
    signInAdmin
    householdIdentifier=$(ensureHouseholdIdentifier)
    claim=$(
        callFunction createClaim \
            "{\"householdIdentifier\": \"${householdIdentifier}\"}"
    )
    claimToken=$(jq --raw-output .result.claimToken <<<"${claim}")
    claimIdentifier=$(jq --raw-output .result.claimIdentifier <<<"${claim}")
    expiresAtMilliseconds=$(jq --raw-output .result.expiresAt <<<"${claim}")

    echo "householdIdentifier: ${householdIdentifier}"
    echo "claimToken: ${claimToken}"
    echo "Write it to the button, then commit. Waiting for the claim..."

    previousStatus=""

    while true; do
        pendingClaim=$(
            readDocument "households/${householdIdentifier}/pendingClaims/${claimIdentifier}"
        )
        status=$(jq --raw-output .fields.status.stringValue <<<"${pendingClaim}")

        if [[ "${status}" != "${previousStatus}" ]]; then
            echo "$(date +%H:%M:%S) status: ${status}"
            previousStatus="${status}"
        fi

        case "${status}" in
        claimed)
            echo "buttonIdentifier: $(jq --raw-output .fields.buttonIdentifier.stringValue <<<"${pendingClaim}")"
            exit 0
            ;;

        failed)
            echo "error: $(jq --raw-output .fields.error.stringValue <<<"${pendingClaim}")"
            exit 1
            ;;

        esac

        if (($(date +%s) * 1000 > expiresAtMilliseconds)); then
            echo "The claim token expired before the button used it."
            exit 1
        fi

        sleep 2
    done
    ;;

*)
    sed -n '2,8p' "$0"
    exit 1
    ;;
esac
