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

    public private(set) var peripheralIdentifiers: [UUID] = []

    private let session = ASAccessorySession()
    private var sessionState = AccessorySessionState.inactive
    private var activationContinuations: [CheckedContinuation<Void, Never>] = []

    public init() {}

    deinit {
        session.invalidate()
    }

    public func activate() async {
        switch sessionState {
        case .activated, .invalidated:
            return

        case .activating:
            break

        case .inactive:
            sessionState = .activating

            session.activate(on: .main) { [weak self] event in
                MainActor.assumeIsolated {
                    self?.handle(event)
                }
            }
        }

        await withCheckedContinuation { continuation in
            activationContinuations.append(continuation)
        }
    }

    public func showPicker(
        name: String,
        productImage: UIImage,
        serviceIdentifier: CBUUID
    ) async throws {
        await activate()

        guard sessionState == .activated else {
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
            sessionState = .activated
            publishPeripheralIdentifiers()
            resumeActivationContinuations()

        case .accessoryAdded, .accessoryChanged, .accessoryRemoved:
            publishPeripheralIdentifiers()

        case .invalidated:
            sessionState = .invalidated
            resumeActivationContinuations()

        default:
            break
        }
    }

    private func publishPeripheralIdentifiers() {
        peripheralIdentifiers = session.accessories.compactMap { accessory in
            accessory.bluetoothIdentifier
        }
    }

    private func resumeActivationContinuations() {
        for continuation in activationContinuations {
            continuation.resume()
        }

        activationContinuations = []
    }
}

private extension Error {

    var isUserCancellation: Bool {
        (self as? ASError)?.code == .userCancelled
    }
}
