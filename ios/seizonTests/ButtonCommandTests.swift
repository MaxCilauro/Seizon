//
//  ButtonCommandTests.swift
//  seizonTests
//

import Testing
import Foundation

@testable import seizon

@MainActor
struct ButtonCommandTests {

    @Test(arguments: [UInt8(1), 15, 240])
    func requestSendsCommandAndWindowMinutes(windowMinutes: UInt8) {
        #expect(ButtonCommand.request(windowMinutes: windowMinutes).data == Data([0x01, windowMinutes]))
    }

    @Test func cancelOrStopAlertSendsCommandOnly() {
        #expect(ButtonCommand.cancelOrStopAlert.data == Data([0x02]))
    }
}
