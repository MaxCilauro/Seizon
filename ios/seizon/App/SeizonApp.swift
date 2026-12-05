//
//  SeizonApp.swift
//  seizon
//

import SwiftUI

@main
struct SeizonApp: App {

    @State private var bluetoothDebugViewModel = BluetoothDebugViewModel()

    var body: some Scene {
        WindowGroup {
            BluetoothDebugView(viewModel: bluetoothDebugViewModel)
        }
    }
}
