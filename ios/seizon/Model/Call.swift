//
//  Call.swift
//  seizon
//

import SwiftData
import Foundation

@Model
final class Call {

    #Index<Call>([\.requestDate])

    var requestDate: Date
    var windowMinutes: Int
    var outcome: CallOutcome

    @Relationship(deleteRule: .nullify, inverse: \ButtonPress.answeredCall)
    var answeringPress: ButtonPress?

    init(requestDate: Date, windowMinutes: Int, outcome: CallOutcome) {
        self.requestDate = requestDate
        self.windowMinutes = windowMinutes
        self.outcome = outcome
    }
}
