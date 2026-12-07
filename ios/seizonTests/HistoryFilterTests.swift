//
//  HistoryFilterTests.swift
//  seizonTests
//

import Testing
import SwiftData
import Foundation

@testable import seizon

@MainActor
struct HistoryFilterTests {

    private let modelContainer = ModelContainer.inMemoryActivity

    @Test func filtersFollowTheSpecOrder() {
        #expect(HistoryFilter.allFilters == [
            .all,
            .kind(.answered),
            .kind(.answeredLate),
            .kind(.expired),
            .kind(.alertStopped),
            .kind(.cancelled),
            .kind(.buttonPressed),
        ])
    }

    @Test func allCountsEveryRow() {
        #expect(HistoryFilter.all.count(in: historyRows()) == 5)
    }

    @Test(arguments: [
        (HistoryRowKind.answered, 0),
        (.answeredLate, 0),
        (.expired, 2),
        (.alertStopped, 1),
        (.cancelled, 1),
        (.buttonPressed, 1),
    ])
    func kindCountsOnlyItsRows(kind: HistoryRowKind, expectedCount: Int) {
        #expect(HistoryFilter.kind(kind).count(in: historyRows()) == expectedCount)
    }

    private func historyRows() -> [HistoryRow] {
        let calls = [
            Call(requestDate: .now, windowMinutes: 15, outcome: .expired),
            Call(requestDate: .now, windowMinutes: 15, outcome: .alertStopped(stopDate: .now, reason: .fromTheApp)),
            Call(requestDate: .now, windowMinutes: 15, outcome: .cancelled(reason: .fromTheApp)),
        ]

        let buttonPresses = [ButtonPress(date: .now)]

        calls.forEach(modelContainer.mainContext.insert)
        buttonPresses.forEach(modelContainer.mainContext.insert)

        return HistoryRow.rows(calls: calls, buttonPresses: buttonPresses)
    }
}
