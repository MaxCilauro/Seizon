//
//  HomeCardState.swift
//  seizon
//

import Foundation

enum HomeCardState: Equatable {

    case starting
    case notSetUp
    case bluetoothOff
    case searching
    case idle
    case ringing(windowEndDate: Date, windowMinutes: Int)
    case alerting(windowEndDate: Date, windowMinutes: Int)
}
