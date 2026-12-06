//
//  CentralManagerDelegateAdapter.swift
//  BluetoothManager
//

import CoreBluetooth

@MainActor
final class CentralManagerDelegateAdapter: NSObject, @MainActor CBCentralManagerDelegate {

    var stateDidUpdate: ((CBManagerState) -> Void)?

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        stateDidUpdate?(central.state)
    }
}
