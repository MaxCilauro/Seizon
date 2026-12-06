//
//  BluetoothCentral.swift
//  BluetoothManager
//

import Foundation
import Observation
import CoreBluetooth

@MainActor
@Observable
public final class BluetoothCentral: NSObject, @MainActor CBCentralManagerDelegate {

    public private(set) var availability = CBManagerState.unknown

    private let centralManager = CBCentralManager(delegate: nil, queue: .main)
    private var peripheralConnections: [UUID: PeripheralConnection] = [:]

    public override init() {
        super.init()
        centralManager.delegate = self
    }

    public func connect(
        toPeripheralWithIdentifier peripheralIdentifier: UUID,
        discoveringService serviceIdentifier: CBUUID,
        characteristics characteristicIdentifiers: [CBUUID]
    ) throws -> PeripheralConnection {
        if let peripheralConnection = peripheralConnections[peripheralIdentifier], !peripheralConnection.state.isDisconnected {
            return peripheralConnection
        }

        guard availability == .poweredOn else {
            throw BluetoothCentralError.bluetoothUnavailable
        }

        guard let peripheral = centralManager.retrievePeripherals(withIdentifiers: [peripheralIdentifier]).first else {
            throw BluetoothCentralError.peripheralNotFound
        }

        let peripheralConnection = PeripheralConnection(
            peripheral: peripheral,
            centralManager: centralManager,
            serviceIdentifier: serviceIdentifier,
            characteristicIdentifiers: characteristicIdentifiers
        )

        peripheralConnections[peripheralIdentifier] = peripheralConnection
        centralManager.connect(peripheral)

        return peripheralConnection
    }

    public func centralManagerDidUpdateState(_ central: CBCentralManager) {
        availability = central.state

        guard availability != .poweredOn else {
            return
        }

        for peripheralConnection in peripheralConnections.values where !peripheralConnection.state.isDisconnected {
            peripheralConnection.state = .disconnected(.bluetoothUnavailable)
        }
    }

    public func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard let peripheralConnection = peripheralConnections[peripheral.identifier], peripheralConnection.state == .connecting else {
            centralManager.cancelPeripheralConnection(peripheral)
            return
        }

        peripheralConnection.didConnect()
    }

    public func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: (any Error)?) {
        guard let peripheralConnection = peripheralConnections[peripheral.identifier], peripheralConnection.state == .connecting else {
            return
        }

        peripheralConnection.state = .disconnected(.connectionFailed)
    }

    public func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: (any Error)?) {
        guard let peripheralConnection = peripheralConnections[peripheral.identifier] else {
            return
        }

        switch peripheralConnection.state {
        case .connecting:
            peripheralConnection.state = .disconnected(.connectionFailed)

        case .discovering, .ready:
            peripheralConnection.state = .disconnected(.connectionLost)

        case .disconnecting(let disconnectionReason):
            peripheralConnection.state = .disconnected(disconnectionReason)

        case .disconnected:
            break
        }
    }
}
