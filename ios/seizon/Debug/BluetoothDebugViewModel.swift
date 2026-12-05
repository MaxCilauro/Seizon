//
//  BluetoothDebugViewModel.swift
//  seizon
//

import Observation
import CoreBluetooth
import BluetoothManager

@Observable
final class BluetoothDebugViewModel {

    private(set) var availability: CBManagerState = .unknown

    var availabilityText: String {
        availability.text
    }

    private let bluetoothCentral: BluetoothCentral

    init(bluetoothCentral: BluetoothCentral = BluetoothCentral()) {
        self.bluetoothCentral = bluetoothCentral
    }

    func observeAvailability() async {
        for await availability in bluetoothCentral.availabilityUpdates {
            self.availability = availability
        }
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
