//
//  BluetoothCentral.swift
//  BluetoothManager
//

import Foundation
import Observation
import CoreBluetooth

@MainActor
@Observable
public final class BluetoothCentral {

    public private(set) var availability = CBManagerState.unknown

    private let centralManager: CBCentralManager
    private let centralManagerDelegateAdapter: CentralManagerDelegateAdapter
    private var peripheralConnections: [UUID: PeripheralConnection] = [:]

    public init() {
        let delegateAdapter = CentralManagerDelegateAdapter()

        centralManagerDelegateAdapter = delegateAdapter
        centralManager = CBCentralManager(delegate: delegateAdapter, queue: .main)
        delegateAdapter.bluetoothCentral = self
    }

    public func connect(toPeripheralWithIdentifier peripheralIdentifier: UUID) throws -> PeripheralConnection {
        if let peripheralConnection = peripheralConnections[peripheralIdentifier], !peripheralConnection.state.isDisconnected {
            return peripheralConnection
        }

        guard availability == .poweredOn else {
            throw BluetoothCentralError.bluetoothUnavailable
        }

        guard let peripheral = centralManager.retrievePeripherals(withIdentifiers: [peripheralIdentifier]).first else {
            throw BluetoothCentralError.peripheralNotFound
        }

        let peripheralConnection = PeripheralConnection(peripheral: peripheral, centralManager: centralManager)

        peripheralConnections[peripheralIdentifier] = peripheralConnection
        centralManager.connect(peripheral)

        return peripheralConnection
    }

    func didUpdateAvailability(_ availability: CBManagerState) {
        self.availability = availability

        guard availability != .poweredOn else {
            return
        }

        for peripheralConnection in peripheralConnections.values where !peripheralConnection.state.isDisconnected {
            peripheralConnection.state = .disconnected(.bluetoothUnavailable)
        }
    }

    func didConnect(_ peripheral: CBPeripheral) {
        guard let peripheralConnection = peripheralConnections[peripheral.identifier], peripheralConnection.state == .connecting else {
            centralManager.cancelPeripheralConnection(peripheral)
            return
        }

        peripheralConnection.peripheralName = peripheral.name
        peripheralConnection.state = .connected
    }

    func didFailToConnect(_ peripheral: CBPeripheral) {
        guard let peripheralConnection = peripheralConnections[peripheral.identifier], peripheralConnection.state == .connecting else {
            return
        }

        peripheralConnection.state = .disconnected(.connectionFailed)
    }

    func didDisconnect(_ peripheral: CBPeripheral) {
        guard let peripheralConnection = peripheralConnections[peripheral.identifier] else {
            return
        }

        switch peripheralConnection.state {
        case .connecting:
            peripheralConnection.state = .disconnected(.connectionFailed)

        case .connected:
            peripheralConnection.state = .disconnected(.connectionLost)

        case .disconnecting:
            peripheralConnection.state = .disconnected(.requested)

        case .disconnected:
            break
        }
    }
}
