//
//  ButtonCard+RingingContent.swift
//  seizon
//

import SwiftUI

extension ButtonCard {

    struct RingingContent: View {

        let windowEndDate: Date
        let windowMinutes: Int
        let cancelCall: () -> Void

        @ScaledMetric private var countdownFontSize = 56.0

        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                Text(.waitingForPressTitle)
                    .font(.title2.weight(.semibold))

                Text(timerInterval: min(Date.now, windowEndDate)...windowEndDate, countsDown: true)
                    .font(.system(size: countdownFontSize, weight: .bold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(.green)

                Text(.windowEndsMessage(windowEndDate.formatted(date: .omitted, time: .shortened), windowMinutes))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Button(.cancelCallAction, role: .destructive, action: cancelCall)
                    .buttonStyle(.prominentCapsule(tint: .red))
                    .padding(.top, 4)
            }
        }
    }
}

#Preview {
    ButtonCard.RingingContent(windowEndDate: .now.addingTimeInterval(15 * 60), windowMinutes: 15) {}
        .padding()
}
