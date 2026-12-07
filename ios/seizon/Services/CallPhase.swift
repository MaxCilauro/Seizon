//
//  CallPhase.swift
//  seizon
//

import Foundation

enum CallPhase: Equatable {

    case waitingForButton
    case idle
    case inCall(ActiveCall, CallStage)

    func next(after callStatus: CallStatus?, receivedDate: Date) -> CallPhase {
        guard let callStatus else {
            return .waitingForButton
        }

        switch callStatus.state {
        case .idle:
            return .idle

        case .ringing:
            let activeCall = ActiveCall(remainingSeconds: Int(callStatus.remainingSeconds), receivedDate: receivedDate)

            return .inCall(activeCall, .ringing)

        case .alerting:
            guard case .inCall(let activeCall, _) = self else {
                return self
            }

            return .inCall(activeCall, .alerting)
        }
    }

    func next(after buttonEvent: ButtonEvent) -> CallPhase {
        switch (buttonEvent.eventType, self) {
        case (.answered, .inCall(_, .ringing)), (.cancelled, .inCall(_, .ringing)), (.pressed, .inCall(_, .alerting)):
            return .idle

        case (.expired, .inCall(let activeCall, .ringing)):
            return .inCall(activeCall, .alerting)

        default:
            return self
        }
    }
}
