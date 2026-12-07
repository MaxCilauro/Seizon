//
//  ButtonCard+BluetoothStatusChip.swift
//  seizon
//

import SwiftUI

extension ButtonCard {

    struct BluetoothStatusChip: View {

        let cardState: HomeCardState

        var body: some View {
            switch cardState {
            case .searching:
                StatusChip(title: .searchingStatus, color: .gray) {
                    ProgressView()
                        .controlSize(.mini)
                }

            case .idle:
                StatusChip(title: .connectedStatus, color: .blue) {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                }

            case .ringing:
                StatusChip(title: .ringingStatus, color: .green) {
                    Image(systemName: "bell")
                }

            case .alerting:
                StatusChip(title: .alertStatus, color: .red) {
                    Image(systemName: "exclamationmark.triangle")
                }

            case .starting, .notSetUp, .bluetoothOff:
                EmptyView()
            }
        }
    }
}

#Preview {
    let activeCall = ActiveCall(requestDate: .now, windowMinutes: 15, windowEndDate: .now.addingTimeInterval(15 * 60))

    VStack {
        ButtonCard.BluetoothStatusChip(cardState: .searching)
        ButtonCard.BluetoothStatusChip(cardState: .idle)
        ButtonCard.BluetoothStatusChip(cardState: .ringing(activeCall))
        ButtonCard.BluetoothStatusChip(cardState: .alerting(activeCall))
    }
}
