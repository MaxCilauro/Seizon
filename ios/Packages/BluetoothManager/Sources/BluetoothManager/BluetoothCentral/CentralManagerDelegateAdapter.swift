//
//  CentralManagerDelegateAdapter.swift
//  BluetoothManager
//

import CoreBluetooth

@MainActor
final class CentralManagerDelegateAdapter: NSObject, @MainActor CBCentralManagerDelegate {

    weak var bluetoothCentral: BluetoothCentral?

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        bluetoothCentral?.didUpdateAvailability(central.state)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        bluetoothCentral?.didConnect(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: (any Error)?) {
        bluetoothCentral?.didFailToConnect(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: (any Error)?) {
        bluetoothCentral?.didDisconnect(peripheral)
    }
}
