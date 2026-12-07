//
//  HistoryView.swift
//  seizon
//

import SwiftUI
import SwiftData

struct HistoryView: View {

    @Query private var calls: [Call]
    @Query private var buttonPresses: [ButtonPress]

    @State private var selectedFilter = HistoryFilter.all

    var body: some View {
        let historyRows = HistoryRow.rows(calls: calls, buttonPresses: buttonPresses)
        let filteredRows = historyRows.filter(selectedFilter.matches)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if historyRows.isEmpty {
                        Text(.noActivityYetMessage)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 120)
                    } else {
                        FilterBar(historyRows: historyRows, selectedFilter: $selectedFilter)

                        if filteredRows.isEmpty {
                            VStack(spacing: 12) {
                                Text(.noActivityMatchesFilterMessage)
                                    .foregroundStyle(.secondary)

                                Button(.showAllAction) {
                                    selectedFilter = .all
                                }
                                .buttonStyle(.glass)
                                .controlSize(.large)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 80)
                        } else {
                            VStack(spacing: 0) {
                                ForEach(filteredRows) { historyRow in
                                    Row(historyRow: historyRow)

                                    if historyRow.id != filteredRows.last?.id {
                                        Divider()
                                    }
                                }
                            }
                            .glassCard()
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            .background {
                AmbientBackground()
            }
            .navigationTitle(.historyTitle)
        }
    }
}

#Preview {
    HistoryView()
        .modelContainer(.inMemoryActivity)
}
