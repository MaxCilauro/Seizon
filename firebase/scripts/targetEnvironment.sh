# Sourced by the simulation scripts. Picks the emulators or the real project.
#   SEIZON_TARGET=emulator (default) or production
#   SEIZON_API_KEY: the project's Web API key, required for production
#   SEIZON_REFRESH_TOKEN: reuse the same admin (and household) across runs

seizonTarget="${SEIZON_TARGET:-emulator}"
scriptsDirectory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

case "${seizonTarget}" in
emulator)
    projectIdentifier="demo-seizon"
    apiKey="emulator"
    identityToolkitUrl="http://127.0.0.1:9099/identitytoolkit.googleapis.com"
    secureTokenUrl="http://127.0.0.1:9099/securetoken.googleapis.com"
    functionsUrl="http://127.0.0.1:5001/${projectIdentifier}/europe-west1"
    firestoreUrl="http://127.0.0.1:8080/v1/projects/${projectIdentifier}/databases/(default)/documents"

    databaseUrl() {
        echo "http://127.0.0.1:9000/$1.json?ns=${projectIdentifier}-default-rtdb"
    }
    ;;

production)
    projectIdentifier="$(jq --raw-output .projects.default "${scriptsDirectory}/../.firebaserc")"
    apiKey="${SEIZON_API_KEY:?export SEIZON_API_KEY (Project settings → General → Web API Key)}"
    identityToolkitUrl="https://identitytoolkit.googleapis.com"
    secureTokenUrl="https://securetoken.googleapis.com"
    functionsUrl="https://europe-west1-${projectIdentifier}.cloudfunctions.net"
    firestoreUrl="https://firestore.googleapis.com/v1/projects/${projectIdentifier}/databases/(default)/documents"

    databaseUrl() {
        echo "https://${projectIdentifier}-default-rtdb.europe-west1.firebasedatabase.app/$1.json"
    }
    ;;

*)
    echo "SEIZON_TARGET must be emulator or production" >&2
    exit 1
    ;;
esac

requestJson() {
    local response

    if ! response=$(curl --silent --show-error --fail-with-body "$@" 2>&1); then
        echo "Request to ${*: -1} failed:" >&2
        echo "${response}" >&2
        return 1
    fi

    echo "${response}"
}

signInAdmin() {
    local session

    if [[ -n "${SEIZON_REFRESH_TOKEN:-}" ]]; then
        session=$(
            requestJson \
                --data "grant_type=refresh_token&refresh_token=${SEIZON_REFRESH_TOKEN}" \
                "${secureTokenUrl}/v1/token?key=${apiKey}"
        )
        adminToken=$(jq --raw-output .id_token <<<"${session}")
        echo "Signed in again with SEIZON_REFRESH_TOKEN" >&2
    else
        session=$(
            requestJson \
                --header "Content-Type: application/json" \
                --data '{"returnSecureToken": true}' \
                "${identityToolkitUrl}/v1/accounts:signUp?key=${apiKey}"
        )
        adminToken=$(jq --raw-output .idToken <<<"${session}")
        echo "New admin. To reuse it:" >&2
        echo "export SEIZON_REFRESH_TOKEN=$(jq --raw-output .refreshToken <<<"${session}")" >&2
    fi
}

callFunction() {
    requestJson \
        --header "Authorization: Bearer ${adminToken}" \
        --header "Content-Type: application/json" \
        --data "{\"data\": $2}" \
        "${functionsUrl}/$1"
}

readDocument() {
    requestJson \
        --header "Authorization: Bearer ${adminToken}" \
        "${firestoreUrl}/$1"
}

ensureHouseholdIdentifier() {
    local response

    response=$(callFunction ensureHousehold '{"timezone": "Europe/Madrid"}') || return 1
    jq --raw-output .result.householdIdentifier <<<"${response}"
}
