//
//  CentralManagerDelegateAdapter.swift
//  BluetoothManager
//

import CoreBluetooth

final class CentralManagerDelegateAdapter: NSObject, CBCentralManagerDelegate {

    var stateDidUpdate: ((CBManagerState) -> Void)?

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        stateDidUpdate?(central.state)
    }
}
