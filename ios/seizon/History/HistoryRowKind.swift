//
//  HistoryRowKind.swift
//  seizon
//

import Foundation

enum HistoryRowKind: CaseIterable {

    case answered
    case answeredLate
    case expired
    case alertStopped
    case cancelled
    case buttonPressed
}

extension HistoryRowKind {

    var title: LocalizedStringResource {
        switch self {
        case .answered:
            .answeredTitle

        case .answeredLate:
            .answeredLateTitle

        case .expired:
            .expiredTitle

        case .alertStopped:
            .alertStoppedTitle

        case .cancelled:
            .cancelledTitle

        case .buttonPressed:
            .buttonPressedTitle
        }
    }
}
