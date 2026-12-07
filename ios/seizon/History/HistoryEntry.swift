//
//  HistoryEntry.swift
//  seizon
//

import SwiftData
import Foundation

@Model
final class HistoryEntry {

    var date: Date
    var kind: HistoryEntryKind
    var windowMinutes: Int?
    var responseSeconds: Int?
    var endedByConnectionLoss: Bool

    init(
        date: Date,
        kind: HistoryEntryKind,
        windowMinutes: Int? = nil,
        responseSeconds: Int? = nil,
        endedByConnectionLoss: Bool = false
    ) {
        self.date = date
        self.kind = kind
        self.windowMinutes = windowMinutes
        self.responseSeconds = responseSeconds
        self.endedByConnectionLoss = endedByConnectionLoss
    }
}

extension HistoryEntry {

    convenience init?(buttonEvent: ButtonEvent, callPhase: CallPhase, receivedDate: Date) {
        let responseSeconds = Int(buttonEvent.responseSeconds)

        switch (buttonEvent.eventType, callPhase) {
        case (.answered, _):
            self.init(
                date: receivedDate.addingTimeInterval(-TimeInterval(responseSeconds)),
                kind: .answered,
                responseSeconds: responseSeconds
            )

        case (.pressed, .inCall(let activeCall, .alerting)):
            self.init(
                date: receivedDate,
                kind: .answeredLate,
                windowMinutes: activeCall.windowMinutes,
                responseSeconds: Int(receivedDate.timeIntervalSince(activeCall.requestDate))
            )

        case (.pressed, _):
            self.init(date: receivedDate, kind: .buttonPressed)

        case (.expired, .inCall(let activeCall, .ringing)):
            self.init(date: activeCall.requestDate, kind: .expired, windowMinutes: activeCall.windowMinutes)

        case (.cancelled, .inCall(let activeCall, .ringing)):
            self.init(date: activeCall.requestDate, kind: .cancelled, windowMinutes: activeCall.windowMinutes)

        case (.expired, _), (.cancelled, _):
            return nil
        }
    }

    convenience init?(callStatus: CallStatus?, callPhase: CallPhase, receivedDate: Date) {
        switch (callStatus?.state, callPhase) {
        case (nil, .inCall(let activeCall, .ringing)):
            self.init(
                date: activeCall.requestDate,
                kind: .cancelled,
                windowMinutes: activeCall.windowMinutes,
                endedByConnectionLoss: true
            )

        case (nil, .inCall(let activeCall, .alerting)):
            self.init(
                date: receivedDate,
                kind: .alertStopped,
                windowMinutes: activeCall.windowMinutes,
                endedByConnectionLoss: true
            )

        case (.idle?, .inCall(let activeCall, .alerting)):
            self.init(date: receivedDate, kind: .alertStopped, windowMinutes: activeCall.windowMinutes)

        default:
            return nil
        }
    }
}
