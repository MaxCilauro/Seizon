//
//  BluetoothCentral.swift
//  BluetoothManager
//

import Observation
import CoreBluetooth

@MainActor
@Observable
public final class BluetoothCentral {

    public private(set) var availability = CBManagerState.unknown

    private let centralManager: CBCentralManager
    private let centralManagerDelegateAdapter: CentralManagerDelegateAdapter

    public init() {
        let delegateAdapter = CentralManagerDelegateAdapter()

        centralManagerDelegateAdapter = delegateAdapter
        centralManager = CBCentralManager(delegate: delegateAdapter, queue: .main)

        delegateAdapter.stateDidUpdate = { [weak self] state in
            self?.availability = state
        }
    }
}
