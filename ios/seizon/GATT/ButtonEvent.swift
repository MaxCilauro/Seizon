//
//  ButtonEvent.swift
//  seizon
//

import Foundation

struct ButtonEvent: Equatable {

    let eventType: ButtonEventType
    let sequence: UInt8
    let responseSeconds: UInt16

    init?(data: Data) {
        let bytes = [UInt8](data)

        guard bytes.count == 4, let eventType = ButtonEventType(rawValue: bytes[0]) else {
            return nil
        }

        self.eventType = eventType
        sequence = bytes[1]
        responseSeconds = UInt16(bytes[2]) | UInt16(bytes[3]) << 8
    }
}
