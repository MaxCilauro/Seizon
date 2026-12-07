//
//  CallServiceTests.swift
//  seizonTests
//

import Testing

@testable import seizon

@MainActor
struct CallServiceTests {

    @Test(arguments: [-1, 0, 241, 256, 300])
    func requestOutsideTheAllowedWindowDoesNotCrash(windowMinutes: Int) {
        let callService = CallService(
            buttonConnection: ButtonConnection(),
            historyStore: HistoryStore(modelContainer: .inMemoryHistory)
        )

        callService.requestPress(windowMinutes: windowMinutes)
    }
}
