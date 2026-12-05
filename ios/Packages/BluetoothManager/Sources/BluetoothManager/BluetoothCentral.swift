//
//  BluetoothCentral.swift
//  BluetoothManager
//

import Dispatch
import CoreBluetooth

public actor BluetoothCentral {

    public nonisolated var availability: CBManagerState {
        availabilityBroadcaster.currentValue
    }

    public nonisolated var availabilityUpdates: AsyncStream<CBManagerState> {
        availabilityBroadcaster.makeStream()
    }

    public nonisolated var unownedExecutor: UnownedSerialExecutor {
        queue.asUnownedSerialExecutor()
    }

    private let queue: DispatchSerialQueue
    private let centralManager: CBCentralManager
    private let centralManagerDelegateAdapter: CentralManagerDelegateAdapter
    private let availabilityBroadcaster: AsyncStreamBroadcaster<CBManagerState>

    public init() {
        let queue = DispatchSerialQueue(label: "BluetoothManager.BluetoothCentral")
        let broadcaster = AsyncStreamBroadcaster(initialValue: CBManagerState.unknown)
        let delegateAdapter = CentralManagerDelegateAdapter()

        delegateAdapter.stateDidUpdate = { state in
            broadcaster.broadcast(state)
        }

        self.queue = queue
        availabilityBroadcaster = broadcaster
        centralManagerDelegateAdapter = delegateAdapter
        centralManager = CBCentralManager(delegate: delegateAdapter, queue: queue)
    }
}
