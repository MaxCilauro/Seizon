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

                statusChip
            }

            Divider()

            content
        }
        .glassCard()
    }

    @ViewBuilder
    private var statusChip: some View {
        switch viewModel.cardState {
        case .searching:
            StatusChip(title: .searchingStatus, color: .gray) {
                ProgressView()
                    .controlSize(.mini)
            }

        case .idle:
            StatusChip(title: .connectedStatus, color: .blue) {
                Image(systemName: "antenna.radiowaves.left.and.right")
            }

        case .starting, .notSetUp, .bluetoothOff:
            EmptyView()
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.cardState {
        case .starting:
            ProgressView()
                .frame(maxWidth: .infinity)

        case .notSetUp:
            NotSetUpCardContent(isSetUpDisabled: viewModel.isShowingPicker) {
                viewModel.setUpButton()
            }

        case .bluetoothOff:
            Label(.turnOnBluetoothMessage, systemImage: "antenna.radiowaves.left.and.right.slash")

        case .searching:
            Text(.lookingForYourButtonMessage)

        case .idle:
            EmptyView()
        }
    }
}

#Preview {
    ButtonCard(viewModel: HomeViewModel(buttonConnection: ButtonConnection()))
        .padding()
        .background {
            AmbientBackground()
        }
}
