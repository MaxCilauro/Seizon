//
//  ButtonConnection.swift
//  seizon
//

import UIKit
import Observation
import CoreBluetooth
import BluetoothManager

@Observable
final class ButtonConnection {

    private(set) var peripheralConnection: PeripheralConnection?

    var isAccessorySessionActivated: Bool {
        bluetoothAccessorySetup.isActivated
    }

    var isButtonAdded: Bool {
        peripheralIdentifier != nil
    }

    var availability: CBManagerState {
        bluetoothCentral.availability
    }

    var callStatus: CallStatus? {
        readyValue(of: GATTIdentifiers.callStatus).flatMap { value in
            CallStatus(data: value)
        }
    }

    var buttonEvent: ButtonEvent? {
        readyValue(of: GATTIdentifiers.buttonEvent).flatMap { value in
            ButtonEvent(data: value)
        }
    }

    private var isInForeground = false

    private var peripheralIdentifier: UUID? {
        bluetoothAccessorySetup.peripheralIdentifiers.first
    }

    private var connectionConditions: ConnectionConditions {
        ConnectionConditions(
            isInForeground: isInForeground,
            availability: availability,
            peripheralIdentifier: peripheralIdentifier,
            connectionState: peripheralConnection?.state
        )
    }

    private let bluetoothCentral = BluetoothCentral()
    private let bluetoothAccessorySetup = BluetoothAccessorySetup()

    init() {
        Task {
            await keepConnectionUpToDate()
        }
    }

    func setUpButton() async throws {
        try await bluetoothAccessorySetup.showPicker(
            name: String(localized: .accessoryPickerName),
            productImage: .buttonPickerImage,
            serviceIdentifier: GATTIdentifiers.service
        )
    }

    func send(_ buttonCommand: ButtonCommand) throws {
        guard let peripheralConnection else {
            throw PeripheralConnectionError.notReady
        }

        try peripheralConnection.write(buttonCommand.data, to: GATTIdentifiers.callCommand)
    }

    func enterForeground() {
        isInForeground = true
    }

    func enterBackground() {
        isInForeground = false
    }

    private func readyValue(of characteristicIdentifier: CBUUID) -> Data? {
        guard let peripheralConnection, peripheralConnection.state == .ready else {
            return nil
        }

        return peripheralConnection.characteristicValues[characteristicIdentifier]
    }

    private func keepConnectionUpToDate() async {
        let connectionConditionUpdates = Observations {
            self.connectionConditions
        }

        for await connectionConditions in connectionConditionUpdates {
            updateConnection(for: connectionConditions)
        }
    }

    private func updateConnection(for connectionConditions: ConnectionConditions) {
        guard connectionConditions.isInForeground,
              connectionConditions.availability == .poweredOn,
              let peripheralIdentifier = connectionConditions.peripheralIdentifier else {
            peripheralConnection?.disconnect()
            return
        }

        if let peripheralConnection, !peripheralConnection.state.isDisconnected {
            guard peripheralConnection.peripheralIdentifier != peripheralIdentifier else {
                return
            }

            peripheralConnection.disconnect()
        }

        connect(toPeripheralWithIdentifier: peripheralIdentifier)
    }

    private func connect(toPeripheralWithIdentifier peripheralIdentifier: UUID) {
        peripheralConnection = try? bluetoothCentral.connect(
            toPeripheralWithIdentifier: peripheralIdentifier,
            discoveringService: GATTIdentifiers.service,
            characteristics: GATTIdentifiers.characteristics
        )
    }
}

private struct ConnectionConditions: Equatable, Sendable {

    let isInForeground: Bool
    let availability: CBManagerState
    let peripheralIdentifier: UUID?
    let connectionState: PeripheralConnectionState?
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
