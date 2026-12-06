//
//  CallStatus.swift
//  seizon
//

import Foundation

struct CallStatus: Equatable {

    let state: CallState
    let remainingSeconds: UInt16

    init?(data: Data) {
        let bytes = [UInt8](data)

        guard bytes.count == 3, let state = CallState(rawValue: bytes[0]) else {
            return nil
        }

        self.state = state
        remainingSeconds = UInt16(bytes[1]) | UInt16(bytes[2]) << 8
    }
}
