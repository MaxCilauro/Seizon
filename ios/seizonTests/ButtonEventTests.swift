//
//  ButtonEventTests.swift
//  seizonTests
//

import Testing
import Foundation

@testable import seizon

@MainActor
struct ButtonEventTests {

    @Test(arguments: [
        (UInt8(0x01), ButtonEventType.answered),
        (0x02, .pressed),
        (0x03, .expired),
        (0x04, .cancelled),
    ])
    func decodesEventType(eventTypeByte: UInt8, expectedEventType: ButtonEventType) {
        let buttonEvent = ButtonEvent(data: Data([eventTypeByte, 0x00, 0x00, 0x00]))

        #expect(buttonEvent?.eventType == expectedEventType)
    }

    @Test func decodesSequenceAndResponseSecondsAsLittleEndian() {
        let buttonEvent = ButtonEvent(data: Data([0x01, 0x07, 0x2C, 0x01]))

        #expect(buttonEvent?.sequence == 7)
        #expect(buttonEvent?.responseSeconds == 300)
    }

    @Test(arguments: [
        Data([0x01, 0x00, 0x00]),
        Data([0x01, 0x00, 0x00, 0x00, 0x00]),
        Data([0x05, 0x00, 0x00, 0x00]),
    ])
    func rejectsInvalidData(data: Data) {
        #expect(ButtonEvent(data: data) == nil)
    }
}
