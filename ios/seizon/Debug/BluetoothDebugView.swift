//
//  BluetoothDebugView.swift
//  seizon
//

import SwiftUI

struct BluetoothDebugView: View {
    let viewModel: BluetoothDebugViewModel

    var body: some View {
        NavigationStack {
            List {
            }
            .navigationTitle("Bluetooth")
        }
    }
}

#Preview {
    BluetoothDebugView(viewModel: BluetoothDebugViewModel())
}
