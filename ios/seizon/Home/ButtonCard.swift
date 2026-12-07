//
//  ButtonCard.swift
//  seizon
//

import SwiftUI

struct ButtonCard: View {

    @ScaledMetric private var iconSize = 44.0

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "button.programmable")
                    .font(.title3)
                    .frame(width: iconSize, height: iconSize)
                    .background(.background.opacity(0.7), in: .circle)
                    .accessibilityHidden(true)

                Text("Button")
                    .font(.headline)
            }

            Divider()
        }
        .glassCard()
    }
}

#Preview {
    ButtonCard()
        .padding()
        .background {
            AmbientBackground()
        }
}
