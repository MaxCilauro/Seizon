# Seizon button firmware

Firmware for the Arduino Uno WiFi Rev2 described in `mvp-specs.md` §3–§6 (v0.4, Bluetooth only). Run the commands from the repository root.

## Toolchain

`firmware/seizon-button/sketch.yaml` pins everything in an `arduino-cli` profile named `seizon`:

| Item | Version |
|---|---|
| Board | `arduino:megaavr:uno2018:mode=off` |
| Platform | `arduino:megaavr` 1.8.8 |
| Library | ArduinoBLE **1.2.2** (1.3.x leaves too little flash) |

The first build downloads them into arduino-cli's own cache. A globally installed ArduinoBLE is not used or changed.

The Arduino IDE ignores profiles. If you build there, install ArduinoBLE 1.2.2 in the Library Manager.

## Build and flash

```sh
arduino-cli compile --profile seizon firmware/seizon-button
arduino-cli board list                                   # find the port, e.g. /dev/cu.usbmodem14101
arduino-cli compile --profile seizon --upload -p <port> firmware/seizon-button
arduino-cli monitor -p <port> -c baudrate=115200
```

The serial log is on by default (`DEBUG_SERIAL` in `config.h`). To build without it:

```sh
arduino-cli compile --profile seizon --build-property "compiler.cpp.extra_flags=-DDEBUG_SERIAL=0" firmware/seizon-button
```

| Build | Flash (of 48,640 B) | RAM (of 6,144 B) |
|---|---|---|
| With serial log | 38,129 B (78%) | 1,259 B (20%) |
| Without serial log | 37,505 B (77%) | 1,104 B (17%) |

## Before the first flash: NINA firmware

Bluetooth runs on the board's NINA-W102 module, which needs NINA firmware 1.2.0 or newer. In Arduino IDE 2: plug in the board, then **Tools › Firmware Updater**, select the Uno WiFi Rev2, and install the latest version. Afterwards, flash this sketch again.

## Wiring (§4.2)

| Signal | Pin | Wiring |
|---|---|---|
| Answer button | D2 | One leg to D2, the other to GND. Pressed = LOW. |
| Red LED | D3 | D3 → 150–220 Ω → LED anode; cathode → GND |
| Green LED | D5 | D5 → 150–220 Ω → LED anode; cathode → GND |
| Blue LED | D6 | D6 → 150–220 Ω → LED anode; cathode → GND |

The LED's longer leg is the anode.

## Modules

| File | Responsibility |
|---|---|
| `seizon-button.ino` | `setup()` / `loop()` |
| `config.h` | Pins, timings, versions, `DEBUG_SERIAL` |
| `src/CallState` | `idle` / `ringing` / `alerting`, timed with `millis()` |
| `src/ButtonInput` | 30 ms debounce, press-down edge, 1 s lockout |
| `src/LightPatterns` | Light priority and blink patterns |
| `src/BluetoothService` | Advertising, the 4 characteristics, connection events |
| `src/Application` | Wires the modules, the watchdog (8 s), the Bluetooth retry (5 s) |

## Testing with nRF Connect (until the iOS app exists)

Write hex values with **write request**. Characteristic UUIDs are `5A1E00xx-6B7C-4D2E-9F3A-1C2B3D4E5F60`.

1. Power on: all lights off, the serial log shows `Bluetooth advertising`. (Red blinking at 200 ms means Bluetooth didn't start: check the NINA firmware.)
2. Scan, connect to `Seizon-XXXX` → blue turns on.
3. Read `…0001` → `02 00 04 00` (protocol 2, firmware 0.4.0). Enable notifications on `…0003` and `…0004`.
4. **Answered:** write `01 01` to `…0002` (1 minute) → green blinks, `…0003` = `01 3C 00`. Press → green solid 3 s, `…0004` = `01 01 xx 00` (answered, response seconds), then `…0003` = `00 00 00`, blue again.
5. **Alert:** write `01 01`, wait 60 s → `…0004` = `03 02 00 00` (expired), `…0003` = `02 00 00`, red blinks fast. Write `02` → red off, `…0003` = `00 00 00`. Or press instead → `…0004` = `02 …` (pressed).
6. **Cancel:** write `01 0F` (15 min), then `02` → `…0004` = `04 …`, `…0003` = `00 00 00`, lights back to blue.
7. **Press while idle:** press → green 3 s, `…0004` = `02 …`.
8. **Ignored commands:** write `01 00` or `01 F1` (0 or 241 minutes), or `01 05` while ringing → nothing changes and nothing is notified.
9. **Connection lost:** start a call, then disconnect in nRF Connect → lights off, the button advertises again, and `…0003` reads `00 00 00` after reconnecting.
10. **Press with no phone connected:** green 3 s only.

The second byte of `…0004` is the event sequence number; it goes up by one with every event, so the values above vary.
