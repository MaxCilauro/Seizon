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

                Section("Call") {
                    LabeledContent("Status", value: viewModel.callStatusText)

                    Stepper("Window: \(viewModel.windowMinutes) min", value: $viewModel.windowMinutes, in: 1...240)
                        .disabled(!viewModel.canRequestPress)

                    Button("Request press") {
                        viewModel.requestPress()
                    }
                    .disabled(!viewModel.canRequestPress)

                    Button("Cancel or stop alert", role: .destructive) {
                        viewModel.cancelOrStopAlert()
                    }
                    .disabled(!viewModel.canCancelOrStopAlert)
                }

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
            .onChange(of: viewModel.callStatusText) {
                viewModel.logCallStatus()
            }
            .onChange(of: viewModel.buttonEventText) {
                viewModel.logButtonEvent()
            }
        }
    }
}

#Preview {
    BluetoothDebugView(viewModel: BluetoothDebugViewModel())
}
