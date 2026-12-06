//
//  PeripheralConnectionState.swift
//  BluetoothManager
//

public enum PeripheralConnectionState: Equatable, Sendable {

    case connecting
    case discovering
    case ready
    case disconnecting(DisconnectionReason)
    case disconnected(DisconnectionReason)

    public var isDisconnected: Bool {
        switch self {
        case .disconnected:
            return true

        default:
            return false
        }
    }
}
