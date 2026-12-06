//
//  BluetoothDebugViewModel.swift
//  seizon
//

import UIKit
import Observation
import CoreBluetooth
import BluetoothManager

@Observable
final class BluetoothDebugViewModel {

    private(set) var pickerError: (any Error)?

    var availabilityText: String {
        bluetoothCentral.availability.text
    }

    var peripheralIdentifiers: [UUID] {
        bluetoothAccessorySetup.peripheralIdentifiers
    }

    var pickerErrorText: String? {
        pickerError?.text
    }

    private let bluetoothCentral: BluetoothCentral
    private let bluetoothAccessorySetup: BluetoothAccessorySetup

    init(
        bluetoothCentral: BluetoothCentral = BluetoothCentral(),
        bluetoothAccessorySetup: BluetoothAccessorySetup = BluetoothAccessorySetup()
    ) {
        self.bluetoothCentral = bluetoothCentral
        self.bluetoothAccessorySetup = bluetoothAccessorySetup
    }

    func activateAccessorySetup() async {
        await bluetoothAccessorySetup.activate()
    }

    func addButton() async {
        pickerError = nil

        do {
            try await bluetoothAccessorySetup.showPicker(
                name: "Seizon button",
                productImage: .buttonPickerImage,
                serviceIdentifier: ButtonProtocolIdentifiers.service
            )
        } catch {
            pickerError = error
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

private extension Error {

    var text: String {
        String(describing: self)
    }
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
