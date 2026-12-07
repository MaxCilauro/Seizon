//
//  ActiveCall.swift
//  seizon
//

import Foundation

struct ActiveCall: Equatable {

    let requestDate: Date
    let windowMinutes: Int
    let windowEndDate: Date
}

extension ActiveCall {

    init(remainingSeconds: Int, receivedDate: Date) {
        windowMinutes = (remainingSeconds + 59) / 60
        windowEndDate = receivedDate.addingTimeInterval(TimeInterval(remainingSeconds))
        requestDate = windowEndDate.addingTimeInterval(-TimeInterval(windowMinutes * 60))
    }
}
