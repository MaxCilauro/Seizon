//
//  BluetoothDebugLogEntry.swift
//  seizon
//

import Foundation

struct BluetoothDebugLogEntry: Identifiable {

    let id = UUID()
    let date: Date
    let message: String
}
