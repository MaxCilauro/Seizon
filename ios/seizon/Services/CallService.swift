//
//  CallService.swift
//  seizon
//

import Foundation
import Observation

@Observable
final class CallService {

    private(set) var callPhase = CallPhase.waitingForButton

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

        try? buttonConnection.send(.request(windowMinutes: UInt8(windowMinutes)))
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
            callPhase = callPhase.next(after: callStatus, receivedDate: .now)
        }
    }
}
