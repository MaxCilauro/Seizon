//
//  BluetoothDebugViewModel.swift
//  seizon
//

import UIKit
import Observation
import CoreBluetooth
import BluetoothManager

@Observable
final class BluetoothDebugViewModel {

    private(set) var pickerError: (any Error)?
    private(set) var isRequestingPicker = false
    private(set) var peripheralConnection: PeripheralConnection?
    private(set) var logEntries: [BluetoothDebugLogEntry] = []

    var windowMinutes: UInt8 = 1

    var availabilityText: String {
        bluetoothCentral.availability.text
    }

    var peripheralIdentifiers: [UUID] {
        bluetoothAccessorySetup.peripheralIdentifiers
    }

    var pickerErrorText: String? {
        pickerError?.text
    }

    var connectionStateText: String {
        peripheralConnection?.state.text ?? "Not connected"
    }

    var peripheralNameText: String? {
        peripheralConnection?.peripheralNameText
    }

    var canAddButton: Bool {
        bluetoothAccessorySetup.isActivated && !isRequestingPicker
    }

    var callStatusText: String {
        callStatus?.text ?? "unknown"
    }

    var buttonEventText: String? {
        buttonEvent?.text
    }

    var canRequestPress: Bool {
        callStatus?.state == .idle
    }

    var canCancelOrStopAlert: Bool {
        callStatus?.state == .ringing || callStatus?.state == .alerting
    }

    var canConnect: Bool {
        peripheralConnection?.state.isDisconnected ?? true
    }

    private var callStatus: CallStatus? {
        guard let peripheralConnection, peripheralConnection.state == .ready else {
            return nil
        }

        return peripheralConnection.characteristicValues[ButtonProtocolIdentifiers.callStatus].flatMap { value in
            CallStatus(data: value)
        }
    }

    private var buttonEvent: ButtonEvent? {
        peripheralConnection?.characteristicValues[ButtonProtocolIdentifiers.buttonEvent].flatMap { value in
            ButtonEvent(data: value)
        }
    }

    private let bluetoothCentral: BluetoothCentral
    private let bluetoothAccessorySetup: BluetoothAccessorySetup

    init(
        bluetoothCentral: BluetoothCentral = BluetoothCentral(),
        bluetoothAccessorySetup: BluetoothAccessorySetup = BluetoothAccessorySetup()
    ) {
        self.bluetoothCentral = bluetoothCentral
        self.bluetoothAccessorySetup = bluetoothAccessorySetup
    }

    func addButton() {
        guard canAddButton else {
            return
        }

        pickerError = nil
        isRequestingPicker = true

        Task {
            await showPicker()
            isRequestingPicker = false
        }
    }

    func connect(toPeripheralWithIdentifier peripheralIdentifier: UUID) {
        do {
            peripheralConnection = try bluetoothCentral.connect(
                toPeripheralWithIdentifier: peripheralIdentifier,
                discoveringService: ButtonProtocolIdentifiers.service,
                characteristics: ButtonProtocolIdentifiers.characteristics
            )
        } catch {
            log("Connection failed: \(error.text)")
        }
    }

    func disconnect() {
        peripheralConnection?.disconnect()
    }

    func requestPress() {
        send(.request(windowMinutes: windowMinutes))
    }

    func cancelOrStopAlert() {
        send(.cancelOrStopAlert)
    }

    func logConnectionState() {
        log("State: \(connectionStateText)")
    }

    func logCallStatus() {
        log("Call status: \(callStatusText)")
    }

    func logButtonEvent() {
        guard let buttonEventText else {
            return
        }

        log("Button event: \(buttonEventText)")
    }

    private func showPicker() async {
        do {
            try await bluetoothAccessorySetup.showPicker(
                name: "Seizon button",
                productImage: .buttonPickerImage,
                serviceIdentifier: ButtonProtocolIdentifiers.service
            )
        } catch {
            pickerError = error
        }
    }

    private func send(_ buttonCommand: ButtonCommand) {
        guard let peripheralConnection else {
            return
        }

        do {
            try peripheralConnection.write(buttonCommand.data, to: ButtonProtocolIdentifiers.callCommand)
            log("Sent \(buttonCommand.text)")
        } catch {
            log("Send failed: \(error.text)")
        }
    }

    private func log(_ message: String) {
        let logEntry = BluetoothDebugLogEntry(date: .now, message: message)

        logEntries.insert(logEntry, at: 0)
    }
}

private extension CBManagerState {

    var text: String {
        switch self {
        case .unknown:
            "unknown"

        case .resetting:
            "resetting"

        case .unsupported:
            "unsupported"

        case .unauthorized:
            "unauthorized"

        case .poweredOff:
            "poweredOff"

        case .poweredOn:
            "poweredOn"

        @unknown default:
            "unknown (\(rawValue))"
        }
    }
}

private extension PeripheralConnection {

    var peripheralNameText: String {
        peripheralName ?? "No name"
    }
}

private extension PeripheralConnectionState {

    var text: String {
        switch self {
        case .connecting:
            "connecting"

        case .discovering:
            "discovering"

        case .ready:
            "ready"

        case .disconnecting(let disconnectionReason):
            "disconnecting (\(disconnectionReason.text))"

        case .disconnected(let disconnectionReason):
            "disconnected (\(disconnectionReason.text))"
        }
    }
}

private extension DisconnectionReason {

    var text: String {
        switch self {
        case .requested:
            "requested"

        case .connectionFailed:
            "connectionFailed"

        case .discoveryFailed:
            "discoveryFailed"

        case .connectionLost:
            "connectionLost"

        case .bluetoothUnavailable:
            "bluetoothUnavailable"
        }
    }
}

private extension ButtonCommand {

    var text: String {
        switch self {
        case .request(let windowMinutes):
            "request (\(windowMinutes) min)"

        case .cancelOrStopAlert:
            "cancelOrStopAlert"
        }
    }
}

private extension CallStatus {

    var text: String {
        switch state {
        case .idle:
            "idle"

        case .ringing:
            "ringing (\(remainingSeconds) s left)"

        case .alerting:
            "alerting"
        }
    }
}

private extension ButtonEvent {

    var text: String {
        "\(eventType.text) #\(sequence) (\(responseSeconds) s)"
    }
}

private extension ButtonEventType {

    var text: String {
        switch self {
        case .answered:
            "answered"

        case .pressed:
            "pressed"

        case .expired:
            "expired"

        case .cancelled:
            "cancelled"
        }
    }
}

private extension Error {

    var text: String {
        String(describing: self)
    }
}

private extension UIImage {

    static var buttonPickerImage: UIImage {
        let canvasSize = CGSize(width: 180, height: 120)
        let symbolConfiguration = UIImage.SymbolConfiguration(pointSize: 72)

        guard let symbolImage = UIImage(systemName: "button.programmable", withConfiguration: symbolConfiguration) else {
            return UIImage()
        }

        let tintedSymbolImage = symbolImage.withTintColor(.systemBlue, renderingMode: .alwaysOriginal)

        let symbolOrigin = CGPoint(
            x: (canvasSize.width - tintedSymbolImage.size.width) / 2,
            y: (canvasSize.height - tintedSymbolImage.size.height) / 2
        )

        return UIGraphicsImageRenderer(size: canvasSize).image { _ in
            tintedSymbolImage.draw(at: symbolOrigin)
        }
    }
}
