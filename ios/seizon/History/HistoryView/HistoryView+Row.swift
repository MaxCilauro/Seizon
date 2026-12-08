//
//  HistoryView+Row.swift
//  seizon
//

import SwiftUI
import SwiftData

extension HistoryView {

    struct Row: View {

        let historyRow: HistoryRow

        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
        @ScaledMetric private var iconSize = 36.0

        private var rowLayout: AnyLayout {
            if dynamicTypeSize.isAccessibilitySize {
                AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            } else {
                AnyLayout(HStackLayout(alignment: .top, spacing: 12))
            }
        }

        var body: some View {
            rowLayout {
                Image(systemName: historyRow.content.kind.systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(historyRow.content.kind.color)
                    .frame(width: iconSize, height: iconSize)
                    .background(historyRow.content.kind.color.opacity(0.14), in: .circle)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(historyRow.content.kind.title)
                        .font(.headline)

                    Text(historyRow.content.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing, spacing: 2) {
                    TimelineView(.everyMidnight) { _ in
                        Text(historyRow.date.relativeDay)
                    }

                    Text(historyRow.date, format: .dateTime.hour().minute())
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
            .padding(.vertical, 12)
            .accessibilityElement(children: .combine)
        }
    }
}

private extension HistoryRowKind {

    var systemImage: String {
        switch self {
        case .answered:
            "checkmark"

        case .answeredLate:
            "clock.badge.checkmark"

        case .expired:
            "exclamationmark.triangle"

        case .alertStopped:
            "bell.slash"

        case .cancelled:
            "xmark"

        case .buttonPressed:
            "smallcircle.filled.circle"
        }
    }

    var color: Color {
        switch self {
        case .answered, .answeredLate:
            .green

        case .expired:
            .red

        case .alertStopped, .cancelled, .buttonPressed:
            .gray
        }
    }
}

private extension HistoryRowContent {

    var detail: LocalizedStringResource {
        switch self {
        case .answered(let responseSeconds):
            .answeredAfterDetail(Duration.seconds(responseSeconds).formatted(.responseTime))

        case .answeredLate(let secondsSinceRequest):
            .pressedAfterRequestDetail(Duration.seconds(secondsSinceRequest).formatted(.lateResponseTime))

        case .expired(let windowMinutes):
            .noPressWithinDetail(windowMinutes)

        case .alertStopped(.fromTheApp):
            .stoppedFromTheAppDetail

        case .alertStopped(.connectionLost):
            .connectionLostDetail

        case .cancelled(let windowMinutes, .fromTheApp):
            .windowDetail(windowMinutes)

        case .cancelled(let windowMinutes, .connectionLost):
            .windowConnectionLostDetail(windowMinutes)

        case .buttonPressed:
            .pressedOutsideACallDetail
        }
    }
}

#Preview {
    let modelContainer = ModelContainer.inMemoryActivity
    let call = Call(requestDate: .now, windowMinutes: 15, outcome: .cancelled(reason: .connectionLost))
    let buttonPress = ButtonPress(date: .now)

    let _ = modelContainer.mainContext.insert(call)
    let _ = modelContainer.mainContext.insert(buttonPress)

    VStack(spacing: 0) {
        ForEach(HistoryRow.rows(calls: [call], buttonPresses: [buttonPress])) { historyRow in
            HistoryView.Row(historyRow: historyRow)
        }
    }
    .glassCard()
    .padding()
    .modelContainer(modelContainer)
}
