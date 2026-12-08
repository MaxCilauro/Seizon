//
//  ActivityChange.swift
//  seizon
//

import Foundation

enum ActivityChange: Equatable {

    case callAnswered(requestDate: Date, windowMinutes: Int, pressDate: Date)
    case callExpired(requestDate: Date, windowMinutes: Int)
    case callCancelled(requestDate: Date, windowMinutes: Int, reason: CallEndReason)
    case alertAnswered(requestDate: Date, pressDate: Date)
    case alertStopped(stopDate: Date, reason: CallEndReason)
    case buttonPressed(pressDate: Date)

    init?(buttonEvent: ButtonEvent, callPhase: CallPhase, receivedDate: Date) {
        switch (buttonEvent.eventType, callPhase) {
        case (.answered, .inCall(let activeCall, .ringing)):
            self = .callAnswered(
                requestDate: receivedDate.addingTimeInterval(-TimeInterval(buttonEvent.responseSeconds)),
                windowMinutes: activeCall.windowMinutes,
                pressDate: receivedDate
            )

        case (.pressed, .inCall(let activeCall, .alerting)):
            self = .alertAnswered(requestDate: activeCall.requestDate, pressDate: receivedDate)

        case (.answered, _), (.pressed, _):
            self = .buttonPressed(pressDate: receivedDate)

        case (.expired, .inCall(let activeCall, .ringing)):
            self = .callExpired(requestDate: activeCall.requestDate, windowMinutes: activeCall.windowMinutes)

        case (.cancelled, .inCall(let activeCall, .ringing)):
            self = .callCancelled(requestDate: activeCall.requestDate, windowMinutes: activeCall.windowMinutes, reason: .fromTheApp)

        case (.expired, _), (.cancelled, _):
            return nil
        }
    }

    init?(callStatus: CallStatus?, callPhase: CallPhase, receivedDate: Date) {
        switch (callStatus?.state, callPhase) {
        case (nil, .inCall(let activeCall, .ringing)):
            self = .callCancelled(requestDate: activeCall.requestDate, windowMinutes: activeCall.windowMinutes, reason: .connectionLost)

        case (nil, .inCall(_, .alerting)):
            self = .alertStopped(stopDate: receivedDate, reason: .connectionLost)

        case (.idle?, .inCall(_, .alerting)):
            self = .alertStopped(stopDate: receivedDate, reason: .fromTheApp)

        default:
            return nil
        }
    }
}
