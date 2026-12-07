//
//  HomeCardState.swift
//  seizon
//

enum HomeCardState: Equatable {

    case starting
    case notSetUp
    case bluetoothOff
    case searching
    case idle
    case ringing(ActiveCall)
    case alerting(ActiveCall)
}
