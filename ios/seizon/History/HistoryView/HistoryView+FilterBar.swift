//
//  HistoryView+FilterBar.swift
//  seizon
//

import SwiftUI

extension HistoryView {

    struct FilterBar: View {

        let historyRows: [HistoryRow]
        @Binding var selectedFilter: HistoryFilter

        var body: some View {
            ScrollView(.horizontal) {
                GlassEffectContainer {
                    HStack(spacing: 8) {
                        ForEach(HistoryFilter.allFilters, id: \.self) { historyFilter in
                            FilterButton(
                                title: historyFilter.title,
                                count: historyFilter.count(in: historyRows),
                                isSelected: historyFilter == selectedFilter
                            ) {
                                selectedFilter = historyFilter
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 2)
                }
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
            .padding(.horizontal, -16)
        }
    }
}

private extension HistoryFilter {

    var title: LocalizedStringResource {
        switch self {
        case .all:
            .allFilter

        case .kind(let kind):
            kind.title
        }
    }
}

#Preview {
    @Previewable @State var selectedFilter = HistoryFilter.all

    HistoryView.FilterBar(historyRows: [], selectedFilter: $selectedFilter)
}
