//
//  ResponseWindowTests.swift
//  seizonTests
//

import Testing

@testable import seizon

@MainActor
struct ResponseWindowTests {

    @Test(arguments: [("1", 1), ("15", 15), ("240", 240), ("015", 15)])
    func acceptsWholeMinutesFromOneTo240(text: String, minutes: Int) {
        #expect(ResponseWindow.minutes(fromText: text) == minutes)
    }

    @Test(arguments: ["", "0", "241", "-5", "1.5", "abc", " 15"])
    func rejectsAnythingElse(text: String) {
        #expect(ResponseWindow.minutes(fromText: text) == nil)
    }

    @Test func defaultIsValid() {
        #expect(ResponseWindow.minutes(fromText: String(ResponseWindow.defaultMinutes)) == 15)
    }
}
