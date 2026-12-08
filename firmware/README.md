# Seizon button firmware

Firmware for the Arduino Uno WiFi Rev2. Run the commands from the repository root.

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
arduino-cli board list # find the port, e.g. /dev/cu.usbmodem14101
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

## Wiring

| Signal | Pin |
|---|---|
| Answer button | D2 |
| Red LED | D3 |
| Green LED | D5 |
| Blue LED | D6 |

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