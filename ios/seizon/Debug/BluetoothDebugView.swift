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
                Section("Availability") {
                    LabeledContent("State", value: viewModel.availabilityText)
                }
            }
            .navigationTitle("Bluetooth")
            .task {
                await viewModel.observeAvailability()
            }
        }
    }
}

#Preview {
    BluetoothDebugView(viewModel: BluetoothDebugViewModel())
}
