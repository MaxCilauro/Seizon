//
//  CallService.swift
//  seizon
//

import Foundation
import Observation

@Observable
final class CallService {

    private(set) var activeCall: ActiveCall?

    private let buttonConnection: ButtonConnection

    init(buttonConnection: ButtonConnection) {
        self.buttonConnection = buttonConnection

        Task {
            await followCallStatus()
        }
    }

    func requestPress(windowMinutes: Int) {
        guard ResponseWindow.allowedMinutes.contains(windowMinutes) else {
            return
        }

        do {
            try buttonConnection.send(.request(windowMinutes: UInt8(windowMinutes)))

            activeCall = ActiveCall(
                requestDate: .now,
                windowMinutes: windowMinutes,
                windowEndDate: .now.addingTimeInterval(TimeInterval(windowMinutes * 60))
            )
        } catch {
            activeCall = nil
        }
    }

    func cancelOrStopAlert() {
        try? buttonConnection.send(.cancelOrStopAlert)
    }

    private func followCallStatus() async {
        let callStatusUpdates = Observations {
            self.buttonConnection.callStatus
        }

        var previousCallStatus: CallStatus?

        for await callStatus in callStatusUpdates where callStatus != previousCallStatus {
            previousCallStatus = callStatus
            update(for: callStatus)
        }
    }

    private func update(for callStatus: CallStatus?) {
        guard let callStatus else {
            activeCall = nil
            return
        }

        switch callStatus.state {
        case .idle:
            activeCall = nil

        case .ringing:
            updateWindowEnd(remainingSeconds: Int(callStatus.remainingSeconds))

        case .alerting:
            break
        }
    }

    private func updateWindowEnd(remainingSeconds: Int) {
        let windowEndDate = Date.now.addingTimeInterval(TimeInterval(remainingSeconds))
        let windowMinutes = activeCall?.windowMinutes ?? (remainingSeconds + 59) / 60
        let requestDate = activeCall?.requestDate ?? windowEndDate.addingTimeInterval(-TimeInterval(windowMinutes * 60))

        activeCall = ActiveCall(
            requestDate: requestDate,
            windowMinutes: windowMinutes,
            windowEndDate: windowEndDate
        )
    }
}
