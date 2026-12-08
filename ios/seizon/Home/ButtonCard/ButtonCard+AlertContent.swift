//
//  ButtonCard+AlertContent.swift
//  seizon
//

import SwiftUI

extension ButtonCard {

    struct AlertContent: View {

        let windowEndDate: Date
        let windowMinutes: Int
        let stopAlert: () -> Void

        @ScaledMetric private var countdownFontSize = 56.0

        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                Text(.noPressInTimeTitle)
                    .font(.title2.weight(.semibold))

                ViewThatFits(in: .horizontal) {
                    Label {
                        Text(Duration.zero, format: .time(pattern: .minuteSecond))
                    } icon: {
                        Image(systemName: "exclamationmark.triangle")
                    }

                    Text(Duration.zero, format: .time(pattern: .minuteSecond))
                }
                .font(.system(size: countdownFontSize, weight: .bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(.red)

                Text(.windowEndedMessage(windowEndDate.formatted(date: .omitted, time: .shortened), windowMinutes))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text(.alertExplanationMessage)
                    .font(.subheadline)

                Button(.stopAlertAction, role: .destructive, action: stopAlert)
                    .buttonStyle(.prominentCapsule(tint: .red))
                    .padding(.top, 4)
            }
        }
    }
}

#Preview {
    ButtonCard.AlertContent(windowEndDate: .now, windowMinutes: 15) {}
        .padding()
}
