# Simulation scripts

Shell scripts that play the iOS app and/or the button against the Firebase backend, using `curl` and `jq`. Run them from `firebase/`.

| Script | Plays | Use it for |
|---|---|---|
| `simulateApp.sh claim` | the app | Claiming a **real button**: prints a claim token to write over Bluetooth, then waits for the claim. |
| `simulateCall.sh request [windowMinutes]` | the app | Starting a call (default 15 min). Prints the `callIdentifier`. |
| `simulateCall.sh cancel <callIdentifier>` | the app | Cancelling a ringing call. |
| `simulateCall.sh stream <channelSecret>` | the button | Watching what a button receives (`toDevice`), until Ctrl-C. |
| `simulateCall.sh press <channelSecret> [eventIdentifier]` | the button | Sending a press. Pass the same `eventIdentifier` twice to check that it counts once. |
| `simulateButtonClaim.sh [hardwareAddress]` | the app **and** the button | Testing the backend without hardware: a full claim end to end. Prints the new `channelSecret`. |

`targetEnvironment.sh` is not run directly: the other scripts load it to pick the target and share the request helpers. Any failed request prints the URL, the HTTP status and the server's error, then the script exits with code 1.

## Environment variables

| Variable | Meaning |
|---|---|
| `SEIZON_TARGET` | `emulator` (default) or `production` (the project in `../.firebaserc`). |
| `SEIZON_API_KEY` | Required for `production`: Firebase console → Project settings → General → **Web API Key**. |
| `SEIZON_REFRESH_TOKEN` | Reuses the same anonymous admin, and so the same household, across runs. Without it, a script signs up a new admin and prints `export SEIZON_REFRESH_TOKEN=...` to stderr. `simulateCall.sh request` and `cancel` require it. |

The admin, its household and its button belong together: run `request` and `cancel` with the refresh token of the admin that claimed the button, or they fail with `No button added yet.`

Never commit these values, or output that shows a `channelSecret` (mvp-specs §5.10).

## Production (real project, real button)

```sh
export SEIZON_TARGET=production SEIZON_API_KEY=<web api key>
scripts/simulateApp.sh claim
# copy the printed export SEIZON_REFRESH_TOKEN=... line and run it
# write the claimToken (plus network name and password) to the button over Bluetooth, then commit
scripts/simulateCall.sh request 1
scripts/simulateCall.sh cancel <callIdentifier>
```

Until the iOS app exists, use a generic Bluetooth app (nRF Connect, LightBlue) to write the provisioning characteristics (mvp-specs §5.3).

To see the data, use the Firebase console (Firestore: `households/{householdIdentifier}/calls`, `presses`, `pendingClaims`) or `firebase functions:log`.

## Emulators

The board can't reach the emulators (they listen on `127.0.0.1` without TLS), so they are only for backend work with simulated buttons.

Start them from `firebase/` with `DATABASE_URL` set. Without it, the functions use a different database namespace than the one our rules (and the `claims` index) are loaded on, and `createClaim` fails with `Index not defined`:

```sh
DATABASE_URL=https://demo-seizon-default-rtdb.firebaseio.com \
    firebase emulators:start --project demo-seizon
```

Then, in another terminal:

```sh
scripts/simulateButtonClaim.sh            # prints the refresh token export and the channelSecret
export SEIZON_REFRESH_TOKEN=...
scripts/simulateCall.sh stream <channelSecret>    # in a third terminal
scripts/simulateCall.sh request 15
scripts/simulateCall.sh press <channelSecret>
```

The Emulator UI at http://127.0.0.1:4000 shows the data. Emulator data is lost when the emulators stop.
