//
//  HistoryRowContent.swift
//  seizon
//

enum HistoryRowContent: Equatable {

    case answered(responseSeconds: Int)
    case answeredLate(secondsSinceRequest: Int)
    case expired(windowMinutes: Int)
    case alertStopped(reason: CallEndReason)
    case cancelled(windowMinutes: Int, reason: CallEndReason)
    case buttonPressed

    var kind: HistoryRowKind {
        switch self {
        case .answered:
            .answered

        case .answeredLate:
            .answeredLate

        case .expired:
            .expired

        case .alertStopped:
            .alertStopped

        case .cancelled:
            .cancelled

        case .buttonPressed:
            .buttonPressed
        }
    }
}
