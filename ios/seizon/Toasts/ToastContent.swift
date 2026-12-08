//
//  ToastContent.swift
//  seizon
//

import Foundation

enum ToastContent: Equatable {

    case answered(responseSeconds: Int)
    case answeredLate(secondsSinceRequest: Int)
    case buttonPressed(pressDate: Date)

    init?(activityChange: ActivityChange) {
        switch activityChange {
        case .callAnswered(let requestDate, _, let pressDate):
            self = .answered(responseSeconds: Int(pressDate.timeIntervalSince(requestDate).rounded()))

        case .alertAnswered(let requestDate, let pressDate):
            self = .answeredLate(secondsSinceRequest: Int(pressDate.timeIntervalSince(requestDate).rounded()))

        case .buttonPressed(let pressDate):
            self = .buttonPressed(pressDate: pressDate)

        case .callExpired, .callCancelled, .alertStopped:
            return nil
        }
    }
}
