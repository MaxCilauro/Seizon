//
//  ButtonCard.swift
//  seizon
//

import SwiftUI

struct ButtonCard: View {

    let viewModel: HomeViewModel

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric private var iconSize = 44.0

    private var headerLayout: AnyLayout {
        if dynamicTypeSize.isAccessibilitySize {
            AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
        } else {
            AnyLayout(HStackLayout(spacing: 12))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            headerLayout {
                HStack(spacing: 12) {
                    Image(systemName: "button.programmable")
                        .font(.title3)
                        .frame(width: iconSize, height: iconSize)
                        .background(.background.opacity(0.7), in: .circle)
                        .accessibilityHidden(true)

                    Text(.buttonCardTitle)
                        .font(.headline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                BluetoothStatusChip(cardState: viewModel.cardState)
            }
            .accessibilityElement(children: .combine)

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
    ButtonCard(viewModel: .preview)
        .padding()
        .background {
            AmbientBackground()
        }
}
