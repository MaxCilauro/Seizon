//
//  BluetoothDebugView.swift
//  seizon
//

import SwiftUI

struct BluetoothDebugView: View {

    @Bindable var viewModel: BluetoothDebugViewModel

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
                        Button {
                            viewModel.connect(toPeripheralWithIdentifier: peripheralIdentifier)
                        } label: {
                            Text(peripheralIdentifier.uuidString)
                                .font(.caption.monospaced())
                        }
                        .disabled(!viewModel.canConnect)
                    }

                    Button("Add button") {
                        viewModel.addButton()
                    }
                    .disabled(!viewModel.canAddButton)

                    if let pickerErrorText = viewModel.pickerErrorText {
                        Text(pickerErrorText)
                            .foregroundStyle(.red)
                    }
                }

                Section("Connection") {
                    LabeledContent("State", value: viewModel.connectionStateText)

                    if let peripheralNameText = viewModel.peripheralNameText {
                        LabeledContent("Name", value: peripheralNameText)
                    }

                    if !viewModel.canConnect {
                        Button("Disconnect", role: .destructive) {
                            viewModel.disconnect()
                        }
                    }
                }

                Section("Commands") {
                    Stepper("Window: \(viewModel.windowMinutes) min", value: $viewModel.windowMinutes, in: 1...240)

                    Button("Request press") {
                        viewModel.requestPress()
                    }

                    Button("Cancel or stop alert", role: .destructive) {
                        viewModel.cancelOrStopAlert()
                    }
                }
                .disabled(!viewModel.canSendCommands)

                Section("Log") {
                    ForEach(viewModel.logEntries) { logEntry in
                        VStack(alignment: .leading) {
                            Text(logEntry.date, format: .dateTime.hour().minute().second())
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Text(logEntry.message)
                                .font(.caption.monospaced())
                        }
                    }
                }
            }
            .navigationTitle("Bluetooth")
            .onChange(of: viewModel.connectionStateText) {
                viewModel.logConnectionState()
            }
        }
    }
}

#Preview {
    BluetoothDebugView(viewModel: BluetoothDebugViewModel())
}
