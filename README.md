# Seizon

A check-in system for someone who lives alone. It has two parts:

- **A physical button** in that person's home, with three lights.
- **An iOS app** for the person checking in on them (the **admin**): a family member or caregiver.

From the app, the admin asks for a sign of life with **Request press now**. The button starts blinking green. When the person presses it, the app shows **Answered** with how long it took, so the admin knows they are alright. If nobody presses it in time, the button switches to alert mode and blinks red until the admin stops the alert or someone presses it.

As this is a prototype, the phone and the button talk over **Bluetooth**. There is no server, no account and no internet connection, and everything is stored on the phone.

## Demo

<video src="demo/demo.mp4" controls width="480"></video>

[Watch the demo video](demo/demo.mp4)

## How it works

```mermaid
sequenceDiagram
    participant Admin as Admin (iOS app)
    participant Button as Button
    participant Person as Person

    Admin->>Button: Request press now (window: 1–240 min, default 15)
    Button->>Button: blinks green
    alt pressed in time
        Person->>Button: press
        Button-->>Admin: answered
        Admin->>Admin: "Answered" toast, History row
    else window ends with no press
        Button->>Button: blinks red (alert mode)
        Button-->>Admin: expired
        Admin->>Admin: card turns red, History row
        Note over Admin,Person: until the admin taps Stop alert<br/>or someone presses the button
    end
```

- **Cancel call** stops a call before the window ends.
- A press outside a call shows a **Button pressed** toast, so the person can also check in on their own.
- **History** lists every call and press: answered, answered late, expired, alert stopped, cancelled and button pressed. It can be filtered by kind.

### The button's lights

| Light | Meaning |
|---|---|
| Blue, solid | Connected to the app, nothing going on |
| Green, slow blink | A call is waiting for a press |
| Green, solid for 3 s | A press was registered |
| Red, fast blink | Alert: the window ended with no press |
| Red, slow blink | Bluetooth failed to start (the button keeps retrying) |
| Off | No phone connected |

## Repository layout

| Folder | What it is |
|---|---|
| [`firmware/`](firmware/README.md) | Arduino sketch for the button: toolchain, wiring, build and flash |
| `ios/` | The Xcode project for the iOS app (`seizon`) and its tests (`seizonTests`) |
| [`ios/Packages/BluetoothManager/`](ios/Packages/BluetoothManager/README.md) | A generic Swift package the app uses to add, connect to and talk to the button |

## Hardware

- Arduino **Uno WiFi Rev2** (its NINA-W102 module is used only for Bluetooth)
- A momentary push button (a 60 mm dome arcade button works well)
- Red, green and blue 5 mm LEDs

The wiring and pins are in the [firmware README](firmware/README.md#wiring-42).

## Getting started

1. **Flash the button.** Follow the [firmware README](firmware/README.md). Update the board's NINA firmware first; Bluetooth needs version 1.2.0 or newer.
2. **Run the app.** Open `ios/seizon.xcodeproj` in Xcode 27 or newer and run the `seizon` scheme on an iPhone with iOS 27 or newer. A free Apple ID (Personal Team) is enough to sign it: the app needs no entitlements and no background modes. Bluetooth doesn't work in the Simulator, so use a real iPhone.
3. **Add the button.** With the button powered and nearby, tap **Set up button** on Home. Pick **Seizon button** in the iOS picker, then tap Connect. The button's light turns blue and Home shows **Connected**.

## The iOS app

- SwiftUI, Observation and Swift Concurrency. No third-party packages.
- History is stored on the phone with SwiftData and is never sent anywhere.
- All strings live in `ios/seizon/Localizable.xcstrings` (English).

| Folder in `ios/seizon/` | Contents |
|---|---|
| `App/` | App entry point and the tab view |
| `Services/` | `ButtonConnection`, `CallService`, `ActivityStore`, `ToastService` |
| `GATT/` | The button's Bluetooth identifiers and byte formats |
| `Model/` | Stored calls and button presses |
| `Home/`, `History/`, `Toasts/` | The screens and the toast |
| `SharedUI/` | Views and helpers used by more than one screen |

### Tests

The tests cover the app logic: the call phases, what each event saves to History, the History rows and filters, the toasts, and the Bluetooth byte formats. The Bluetooth connection itself is checked on a real iPhone with the button.

```sh
cd ios
xcodebuild test -project seizon.xcodeproj -scheme seizon \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=27.0'
```
