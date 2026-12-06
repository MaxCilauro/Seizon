//
//  BluetoothAccessorySetup.swift
//  BluetoothManager
//

import UIKit
import Observation
import CoreBluetooth
import AccessorySetupKit

@MainActor
@Observable
public final class BluetoothAccessorySetup {

    public private(set) var isActivated = false
    public private(set) var peripheralIdentifiers: [UUID] = []

    private let session = ASAccessorySession()

    public init() {
        session.activate(on: .main) { [weak self] event in
            MainActor.assumeIsolated {
                self?.handle(event)
            }
        }
    }

    deinit {
        session.invalidate()
    }

    public func showPicker(
        name: String,
        productImage: UIImage,
        serviceIdentifier: CBUUID
    ) async throws {
        guard isActivated else {
            throw BluetoothAccessorySetupError.sessionNotActive
        }

        let descriptor = ASDiscoveryDescriptor()

        descriptor.bluetoothServiceUUID = serviceIdentifier

        let displayItem = ASPickerDisplayItem(
            name: name,
            productImage: productImage,
            descriptor: descriptor
        )

        do {
            try await session.showPicker(for: [displayItem])
        } catch where error.isUserCancellation {
            return
        }
    }

    private func handle(_ event: ASAccessoryEvent) {
        switch event.eventType {
        case .activated:
            isActivated = true
            publishPeripheralIdentifiers()

        case .accessoryAdded, .accessoryChanged, .accessoryRemoved:
            publishPeripheralIdentifiers()

        case .invalidated:
            isActivated = false

        default:
            break
        }
    }

    private func publishPeripheralIdentifiers() {
        peripheralIdentifiers = session.accessories.compactMap { accessory in
            accessory.bluetoothIdentifier
        }
    }
}

private extension Error {

    var isUserCancellation: Bool {
        (self as? ASError)?.code == .userCancelled
    }
}
