# BluetoothManager

A small, generic Swift package for talking to one Bluetooth Low Energy accessory from an iOS app. It knows nothing about any particular device: you pass in service and characteristic identifiers, and you decode the bytes yourself.

- **iOS 27+**, Swift 6.2, no dependencies.
- **AccessorySetupKit** adds the accessory with the system picker.
- **CoreBluetooth** does everything after that: connect, discover, subscribe, read, write.
- Everything runs on the **main actor**. State is exposed as **`@Observable`** properties, so SwiftUI views and view models read it directly. 

## The flow

```mermaid
flowchart LR
    accessorySetup["<b>BluetoothAccessorySetup</b><br/>init activates the session<br/>isActivated<br/>showPicker(…)"]
    central["<b>BluetoothCentral</b><br/>availability<br/>connect(toPeripheralWithIdentifier:<br/>discoveringService:characteristics:)"]
    connection["<b>PeripheralConnection</b><br/>state<br/>characteristicValues<br/>write(_:to:)<br/>disconnect()"]

    accessorySetup -- "peripheralIdentifiers" --> central
    central -- "returns" --> connection
```

The connection's `state`:

```mermaid
stateDiagram-v2
    [*] --> connecting
    connecting --> discovering: connected
    connecting --> disconnected: connection failed, or disconnect()
    discovering --> ready: characteristics found, subscribed and read
    discovering --> disconnecting: discovery failed, or disconnect()
    ready --> disconnecting: disconnect(), or a subscription failed
    discovering --> disconnected: link lost
    ready --> disconnected: link lost
    disconnecting --> disconnected: link closed
    disconnected --> [*]
```

Every `disconnecting` and `disconnected` state carries a `DisconnectionReason`. Bluetooth turning off moves any active connection straight to `disconnected(bluetoothUnavailable)`.

### 1. Add the accessory: `BluetoothAccessorySetup`

- Creating it activates an `ASAccessorySession`. `isActivated` becomes `true` once the session is ready.
- `peripheralIdentifiers` lists the Bluetooth identifier of every accessory the app has added. It is filled on activation and kept up to date when an accessory is added, changed or removed (removal happens in iOS Settings).
- `showPicker(name:productImage:serviceIdentifier:)` shows the system picker for accessories that advertise that service. It throws `BluetoothAccessorySetupError.sessionNotActive` if the session isn't activated yet, so enable your button on `isActivated`. Closing the picker without adding anything is not an error. The added accessory appears in `peripheralIdentifiers`; the method itself returns nothing.
- iOS rate-limits repeated picker calls (`ASError` code 550).

### 2. Connect: `BluetoothCentral`

- `availability` mirrors `CBCentralManager.state`. With AccessorySetupKit it only reaches `.poweredOn` once at least one accessory has been added.
- `connect(toPeripheralWithIdentifier:discoveringService:characteristics:)` starts connecting and returns a `PeripheralConnection` straight away. It throws only for problems it knows about immediately: `BluetoothCentralError.bluetoothUnavailable` or `.peripheralNotFound`. If a connection to that peripheral is still active, you get the same object back.

### 3. Use the connection: `PeripheralConnection`

- `state` (`PeripheralConnectionState`):
  - `connecting` → `discovering` (finding the service and characteristics) → `ready`.
  - `disconnecting(reason)` while the link closes, then `disconnected(reason)`.
  - `DisconnectionReason`: `requested`, `connectionFailed`, `discoveryFailed` (the service or a characteristic is missing, or a subscription failed), `connectionLost`, `bluetoothUnavailable`.
- On the way to `ready`, it subscribes to every requested characteristic that supports notifications and reads every one that supports reads.
- `characteristicValues` holds the latest bytes received for each characteristic, keyed by `CBUUID`.
- `write(_:to:)` writes with response. It throws `PeripheralConnectionError.notReady` unless the state is `ready`, and `.characteristicNotDiscovered` for a characteristic that wasn't requested.
- `disconnect()` closes the connection, or cancels it while still connecting.

## Usage

```swift
import SwiftUI
import CoreBluetooth
import BluetoothManager

@MainActor
@Observable
final class AccessoryModel {

    private(set) var peripheralConnection: PeripheralConnection?

    let bluetoothAccessorySetup = BluetoothAccessorySetup()
    let bluetoothCentral = BluetoothCentral()

    private let serviceIdentifier = CBUUID(string: "…")
    private let commandIdentifier = CBUUID(string: "…")
    private let statusIdentifier = CBUUID(string: "…")

    var latestStatus: Data? {
        peripheralConnection?.characteristicValues[statusIdentifier]
    }

    func addAccessory(productImage: UIImage) async throws {
        try await bluetoothAccessorySetup.showPicker(
            name: "My accessory",
            productImage: productImage,
            serviceIdentifier: serviceIdentifier
        )
    }

    func connect() throws {
        guard let peripheralIdentifier = bluetoothAccessorySetup.peripheralIdentifiers.first else {
            return
        }

        peripheralConnection = try bluetoothCentral.connect(
            toPeripheralWithIdentifier: peripheralIdentifier,
            discoveringService: serviceIdentifier,
            characteristics: [commandIdentifier, statusIdentifier]
        )
    }

    func send(_ command: Data) throws {
        try peripheralConnection?.write(command, to: commandIdentifier)
    }
}
```

Views read `peripheralConnection?.state`, `latestStatus` and the package's properties directly. Use `.onChange` to react to a change, for example to log it.

## What the app provides

- **Info.plist:**
  - `NSAccessorySetupKitSupports` = [`Bluetooth`]
  - `NSAccessorySetupBluetoothServices` = [the service identifier, upper case]. It must match the service passed to `showPicker`, or the picker fails.
  - No `NSBluetoothAlwaysUsageDescription`.
- **Decoding:** the package only deals in `Data`. Turning bytes into your device's types is up to the app.

## Known limits

These are deliberate, to keep the package small:

- **No connection timeout.** CoreBluetooth keeps a connection attempt pending until the accessory appears; call `disconnect()` to give up.
- **No write confirmation.** `write` returns once the write is handed to CoreBluetooth. Learn the result from the accessory's own state.
- **Error details are dropped.** Failures become a `DisconnectionReason`; CoreBluetooth's error objects are not kept. Read errors are ignored.
- **Values can merge.** `characteristicValues` keeps only the latest value per characteristic, so two notifications on the same characteristic in quick succession can show up as one.
- **`ready` doesn't wait for subscriptions to be confirmed.** A notification in the first milliseconds after `ready` can be missed.
- **CoreBluetooth delegate methods are public.** `BluetoothCentral` and `PeripheralConnection` are the delegates themselves. Don't call those methods from the app.
- **Bluetooth logic has no unit tests.** CoreBluetooth can't be faked without wrapping it; check behaviour on a device.
