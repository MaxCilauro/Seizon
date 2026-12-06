//
//  PeripheralConnection.swift
//  BluetoothManager
//

import Foundation
import Observation
import CoreBluetooth

@MainActor
@Observable
public final class PeripheralConnection: NSObject, @MainActor CBPeripheralDelegate {

    public var peripheralIdentifier: UUID {
        peripheral.identifier
    }

    public internal(set) var peripheralName: String?
    public internal(set) var state = PeripheralConnectionState.connecting
    public private(set) var characteristicValues: [CBUUID: Data] = [:]

    private let peripheral: CBPeripheral
    private let centralManager: CBCentralManager
    private let serviceIdentifier: CBUUID
    private let characteristicIdentifiers: [CBUUID]
    private var characteristics: [CBUUID: CBCharacteristic] = [:]

    init(
        peripheral: CBPeripheral,
        centralManager: CBCentralManager,
        serviceIdentifier: CBUUID,
        characteristicIdentifiers: [CBUUID]
    ) {
        self.peripheral = peripheral
        self.centralManager = centralManager
        self.serviceIdentifier = serviceIdentifier
        self.characteristicIdentifiers = characteristicIdentifiers
        peripheralName = peripheral.name

        super.init()
        peripheral.delegate = self
    }

    public func disconnect() {
        switch state {
        case .connecting:
            state = .disconnected(.requested)
            centralManager.cancelPeripheralConnection(peripheral)

        case .discovering, .ready:
            state = .disconnecting(.requested)
            centralManager.cancelPeripheralConnection(peripheral)

        case .disconnecting, .disconnected:
            break
        }
    }

    public func write(_ data: Data, to characteristicIdentifier: CBUUID) throws {
        guard state == .ready else {
            throw PeripheralConnectionError.notReady
        }

        guard let characteristic = characteristics[characteristicIdentifier] else {
            throw PeripheralConnectionError.characteristicNotDiscovered
        }

        peripheral.writeValue(data, for: characteristic, type: .withResponse)
    }

    func didConnect() {
        peripheralName = peripheral.name
        state = .discovering
        peripheral.discoverServices([serviceIdentifier])
    }

    public func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: (any Error)?) {
        guard state == .discovering else {
            return
        }

        let service = peripheral.services?.first { service in
            service.uuid == serviceIdentifier
        }

        guard error == nil, let service else {
            failDiscovery()
            return
        }

        peripheral.discoverCharacteristics(characteristicIdentifiers, for: service)
    }

    public func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: (any Error)?) {
        guard state == .discovering, service.uuid == serviceIdentifier else {
            return
        }

        for characteristic in service.characteristics ?? [] {
            characteristics[characteristic.uuid] = characteristic
        }

        let foundAllCharacteristics = characteristicIdentifiers.allSatisfy { characteristicIdentifier in
            characteristics[characteristicIdentifier] != nil
        }

        guard error == nil, foundAllCharacteristics else {
            failDiscovery()
            return
        }

        for characteristicIdentifier in characteristicIdentifiers {
            guard let characteristic = characteristics[characteristicIdentifier] else {
                continue
            }

            if characteristic.properties.contains(.notify) {
                peripheral.setNotifyValue(true, for: characteristic)
            }

            if characteristic.properties.contains(.read) {
                peripheral.readValue(for: characteristic)
            }
        }

        state = .ready
    }

    public func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: (any Error)?) {
        guard error != nil, state == .ready else {
            return
        }

        failDiscovery()
    }

    public func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: (any Error)?) {
        guard error == nil, let value = characteristic.value else {
            return
        }

        characteristicValues[characteristic.uuid] = value
    }

    private func failDiscovery() {
        state = .disconnecting(.discoveryFailed)
        centralManager.cancelPeripheralConnection(peripheral)
    }
}
