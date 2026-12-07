//
//  CallOutcome.swift
//  seizon
//

import Foundation

nonisolated enum CallOutcome: Codable, Equatable {

    case answered
    case cancelled(reason: CallEndReason)
    case expired
    case answeredLate
    case alertStopped(stopDate: Date, reason: CallEndReason)
}
