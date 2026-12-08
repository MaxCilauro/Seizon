//
//  ToastCapsule.swift
//  seizon
//

import SwiftUI

struct ToastCapsule: View {

    let content: ToastContent
    let dismiss: () -> Void

    var body: some View {
        Button(action: dismiss) {
            HStack(spacing: 12) {
                Image(systemName: content.systemImage)
                    .font(.headline)
                    .foregroundStyle(content.color)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(content.title)
                        .font(.headline)

                    Text(content.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .capsule)
        .accessibilityElement(children: .combine)
        .onAppear {
            AccessibilityNotification.Announcement("\(String(localized: content.title)), \(String(localized: content.detail))").post()
        }
    }
}

private extension ToastContent {

    var systemImage: String {
        switch self {
        case .answered:
            "checkmark"

        case .answeredLate:
            "clock.badge.checkmark"

        case .buttonPressed:
            "smallcircle.filled.circle"
        }
    }

    var color: Color {
        switch self {
        case .answered, .answeredLate:
            .green

        case .buttonPressed:
            .gray
        }
    }

    var title: LocalizedStringResource {
        switch self {
        case .answered:
            .answeredTitle

        case .answeredLate:
            .answeredLateTitle

        case .buttonPressed:
            .buttonPressedTitle
        }
    }

    var detail: LocalizedStringResource {
        switch self {
        case .answered(let responseSeconds):
            .answeredToastDetail(Duration.seconds(responseSeconds).formatted(.responseTime))

        case .answeredLate(let secondsSinceRequest):
            .answeredToastDetail(Duration.seconds(secondsSinceRequest).formatted(.lateResponseTime))

        case .buttonPressed(let pressDate):
            .buttonPressedToastDetail(pressDate.formatted(date: .omitted, time: .shortened))
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        ToastCapsule(content: .answered(responseSeconds: 130)) {}

        ToastCapsule(content: .answeredLate(secondsSinceRequest: 1_020)) {}

        ToastCapsule(content: .buttonPressed(pressDate: .now)) {}
    }
    .padding()
    .background {
        AmbientBackground()
    }
}
