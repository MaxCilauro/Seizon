//
//  DisconnectionReason.swift
//  BluetoothManager
//

public enum DisconnectionReason: Equatable, Sendable {

    case requested
    case connectionFailed
    case discoveryFailed
    case connectionLost
    case bluetoothUnavailable
}
