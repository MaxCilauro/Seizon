//
//  HistoryRow.swift
//  seizon
//

import SwiftData
import Foundation

struct HistoryRow: Identifiable {

    struct Identifier: Hashable {

        let sourceIdentifier: PersistentIdentifier
        let kind: HistoryRowKind
    }

    let id: Identifier
    let date: Date
    let content: HistoryRowContent

    init(sourceIdentifier: PersistentIdentifier, date: Date, content: HistoryRowContent) {
        id = Identifier(sourceIdentifier: sourceIdentifier, kind: content.kind)
        self.date = date
        self.content = content
    }
}

extension HistoryRow {

    static func rows(calls: [Call], buttonPresses: [ButtonPress]) -> [HistoryRow] {
        let callRows = calls.flatMap(rows(for:))

        let pressRows = buttonPresses
            .filter { buttonPress in buttonPress.answeredCall == nil }
            .map { buttonPress in HistoryRow(sourceIdentifier: buttonPress.persistentModelID, date: buttonPress.date, content: .buttonPressed) }

        return (callRows + pressRows).sorted { firstRow, secondRow in
            firstRow.date > secondRow.date
        }
    }

    private static func rows(for call: Call) -> [HistoryRow] {
        let expiredRow = HistoryRow(
            sourceIdentifier: call.persistentModelID,
            date: call.requestDate,
            content: .expired(windowMinutes: call.windowMinutes)
        )

        switch call.outcome {
        case .answered:
            guard let answeringPress = call.answeringPress else {
                return []
            }

            let responseSeconds = secondsBetween(call.requestDate, and: answeringPress.date)

            return [HistoryRow(sourceIdentifier: call.persistentModelID, date: call.requestDate, content: .answered(responseSeconds: responseSeconds))]

        case .cancelled(let reason):
            let content = HistoryRowContent.cancelled(windowMinutes: call.windowMinutes, reason: reason)

            return [HistoryRow(sourceIdentifier: call.persistentModelID, date: call.requestDate, content: content)]

        case .expired:
            return [expiredRow]

        case .answeredLate:
            guard let answeringPress = call.answeringPress else {
                return [expiredRow]
            }

            let secondsSinceRequest = secondsBetween(call.requestDate, and: answeringPress.date)
            let content = HistoryRowContent.answeredLate(secondsSinceRequest: secondsSinceRequest)

            return [expiredRow, HistoryRow(sourceIdentifier: call.persistentModelID, date: answeringPress.date, content: content)]

        case .alertStopped(let stopDate, let reason):
            return [expiredRow, HistoryRow(sourceIdentifier: call.persistentModelID, date: stopDate, content: .alertStopped(reason: reason))]
        }
    }

    private static func secondsBetween(_ startDate: Date, and endDate: Date) -> Int {
        Int(endDate.timeIntervalSince(startDate).rounded())
    }
}
