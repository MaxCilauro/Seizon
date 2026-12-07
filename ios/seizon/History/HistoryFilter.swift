//
//  HistoryFilter.swift
//  seizon
//

enum HistoryFilter: Hashable {

    case all
    case kind(HistoryRowKind)

    static var allFilters: [HistoryFilter] {
        [.all] + HistoryRowKind.allCases.map(HistoryFilter.kind)
    }

    func matches(_ historyRow: HistoryRow) -> Bool {
        switch self {
        case .all:
            true

        case .kind(let kind):
            historyRow.content.kind == kind
        }
    }

    func count(in historyRows: [HistoryRow]) -> Int {
        historyRows.filter(matches).count
    }
}
