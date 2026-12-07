//
//  CallServiceTests.swift
//  seizonTests
//

import Testing

@testable import seizon

@MainActor
struct CallServiceTests {

    @Test(arguments: [-1, 0, 241, 256, 300])
    func requestOutsideTheAllowedWindowIsIgnored(windowMinutes: Int) {
        let callService = CallService(buttonConnection: ButtonConnection())

        callService.requestPress(windowMinutes: windowMinutes)

        #expect(callService.activeCall == nil)
    }
}
