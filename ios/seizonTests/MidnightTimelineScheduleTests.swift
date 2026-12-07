//
//  MidnightTimelineScheduleTests.swift
//  seizonTests
//

import Testing
import SwiftUI

@testable import seizon

@MainActor
struct MidnightTimelineScheduleTests {

    @Test func entriesAreTheStartThenEachFollowingMidnight() throws {
        let calendar = Calendar.autoupdatingCurrent
        let startDate = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 19, minute: 33)))

        let entries = Array(MidnightTimelineSchedule().entries(from: startDate, mode: .normal).prefix(3))

        let firstMidnight = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 8)))
        let secondMidnight = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 9)))

        #expect(entries == [startDate, firstMidnight, secondMidnight])
    }
}
