//
//  HistoryView.swift
//  seizon
//

import SwiftUI
import SwiftData

struct HistoryView: View {

    @Query(sort: \HistoryEntry.date, order: .reverse) private var historyEntries: [HistoryEntry]

    var body: some View {
        NavigationStack {
            ScrollView {
                if historyEntries.isEmpty {
                    Text(.noActivityYetMessage)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 120)
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(historyEntries) { historyEntry in
                            HStack {
                                Text(historyEntry.kind.title)
                                    .font(.headline)
                                    .frame(maxWidth: .infinity, alignment: .leading)

                                Text(historyEntry.date, format: .dateTime.day().month().hour().minute().second())
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .glassCard()
                    .padding(.horizontal, 16)
                }
            }
            .background {
                AmbientBackground()
            }
            .navigationTitle(.historyTitle)
        }
    }
}

private extension HistoryEntryKind {

    var title: LocalizedStringResource {
        switch self {
        case .answered:
            .answeredTitle

        case .answeredLate:
            .answeredLateTitle

        case .expired:
            .expiredTitle

        case .alertStopped:
            .alertStoppedTitle

        case .cancelled:
            .cancelledTitle

        case .buttonPressed:
            .buttonPressedTitle
        }
    }
}

#Preview {
    HistoryView()
        .modelContainer(for: HistoryEntry.self, inMemory: true)
}
