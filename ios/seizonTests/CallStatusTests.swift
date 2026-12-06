//
//  CallStatusTests.swift
//  seizonTests
//

import Testing
import Foundation

@testable import seizon

@MainActor
struct CallStatusTests {

    @Test(arguments: [
        (UInt8(0), CallState.idle),
        (1, .ringing),
        (2, .alerting),
    ])
    func decodesState(stateByte: UInt8, expectedState: CallState) {
        let callStatus = CallStatus(data: Data([stateByte, 0x00, 0x00]))

        #expect(callStatus?.state == expectedState)
    }

    @Test func decodesRemainingSecondsAsLittleEndian() {
        let callStatus = CallStatus(data: Data([0x01, 0x84, 0x03]))

        #expect(callStatus?.remainingSeconds == 900)
    }

    @Test(arguments: [
        Data([0x00, 0x00]),
        Data([0x00, 0x00, 0x00, 0x00]),
        Data([0x03, 0x00, 0x00]),
    ])
    func rejectsInvalidData(data: Data) {
        #expect(CallStatus(data: data) == nil)
    }
}
