//
//  DisconnectionReason.swift
//  BluetoothManager
//

public enum DisconnectionReason: Equatable, Sendable {

    case requested
    case connectionFailed
    case connectionLost
    case bluetoothUnavailable
}
