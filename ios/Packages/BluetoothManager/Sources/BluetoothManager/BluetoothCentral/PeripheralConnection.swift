//
//  PeripheralConnection.swift
//  BluetoothManager
//

import Foundation
import Observation
import CoreBluetooth

@MainActor
@Observable
public final class PeripheralConnection {

    public var peripheralIdentifier: UUID {
        peripheral.identifier
    }

    public internal(set) var peripheralName: String?
    public internal(set) var state = PeripheralConnectionState.connecting

    private let peripheral: CBPeripheral
    private let centralManager: CBCentralManager

    init(peripheral: CBPeripheral, centralManager: CBCentralManager) {
        self.peripheral = peripheral
        self.centralManager = centralManager
        peripheralName = peripheral.name
    }

    public func disconnect() {
        switch state {
        case .connecting:
            state = .disconnected(.requested)
            centralManager.cancelPeripheralConnection(peripheral)

        case .connected:
            state = .disconnecting
            centralManager.cancelPeripheralConnection(peripheral)

        case .disconnecting, .disconnected:
            break
        }
    }
}
