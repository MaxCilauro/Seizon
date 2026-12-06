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

                Section("Accessory") {
                    if viewModel.peripheralIdentifiers.isEmpty {
                        Text("No button added")
                            .foregroundStyle(.secondary)
                    }

                    ForEach(viewModel.peripheralIdentifiers, id: \.self) { peripheralIdentifier in
                        Text(peripheralIdentifier.uuidString)
                            .font(.caption.monospaced())
                    }

                    Button("Add button") {
                        Task {
                            await viewModel.addButton()
                        }
                    }

                    if let pickerErrorText = viewModel.pickerErrorText {
                        Text(pickerErrorText)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Bluetooth")
            .task {
                await viewModel.activateAccessorySetup()
            }
        }
    }
}

#Preview {
    BluetoothDebugView(viewModel: BluetoothDebugViewModel())
}
