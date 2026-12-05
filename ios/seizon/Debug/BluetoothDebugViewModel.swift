//
//  BluetoothDebugViewModel.swift
//  seizon
//

import Observation
import BluetoothManager

@Observable
final class BluetoothDebugViewModel {
    private let bluetoothCentral: BluetoothCentral

    init(bluetoothCentral: BluetoothCentral = BluetoothCentral()) {
        self.bluetoothCentral = bluetoothCentral
    }
}
