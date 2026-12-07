//
//  ButtonCard.swift
//  seizon
//

import SwiftUI

struct ButtonCard: View {

    let viewModel: HomeViewModel

    @ScaledMetric private var iconSize = 44.0

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "button.programmable")
                    .font(.title3)
                    .frame(width: iconSize, height: iconSize)
                    .background(.background.opacity(0.7), in: .circle)
                    .accessibilityHidden(true)

                Text(.buttonCardTitle)
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)

                BluetoothStatusChip(cardState: viewModel.cardState)
            }

            Divider()

            Content(viewModel: viewModel)
        }
        .glassCard(tint: viewModel.cardState.cardTint)
    }
}

private extension HomeCardState {

    var cardTint: Color? {
        switch self {
        case .ringing:
            .green

        case .alerting:
            .red

        case .starting, .notSetUp, .bluetoothOff, .searching, .idle:
            nil
        }
    }
}

#Preview {
    let buttonConnection = ButtonConnection()

    ButtonCard(viewModel: HomeViewModel(buttonConnection: buttonConnection, callService: CallService(buttonConnection: buttonConnection)))
        .padding()
        .background {
            AmbientBackground()
        }
}
