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
    private let activityStore: ActivityStore
    private let toastService: ToastService

    init(buttonConnection: ButtonConnection, activityStore: ActivityStore, toastService: ToastService) {
        self.buttonConnection = buttonConnection
        self.activityStore = activityStore
        self.toastService = toastService

        Task {
            await followButton()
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

    private func followButton() async {
        let buttonUpdates = Observations {
            ButtonUpdate(callStatus: self.buttonConnection.callStatus, buttonEvent: self.buttonConnection.buttonEvent)
        }

        var previousButtonUpdate = ButtonUpdate(callStatus: nil, buttonEvent: nil)

        for await buttonUpdate in buttonUpdates where buttonUpdate != previousButtonUpdate {
            let receivedDate = Date.now

            if let buttonEvent = buttonUpdate.buttonEvent, buttonEvent != previousButtonUpdate.buttonEvent {
                handle(buttonEvent, receivedDate: receivedDate)
            }

            if buttonUpdate.callStatus != previousButtonUpdate.callStatus {
                update(for: buttonUpdate.callStatus, receivedDate: receivedDate)
            }

            previousButtonUpdate = buttonUpdate
        }
    }

    private func handle(_ buttonEvent: ButtonEvent, receivedDate: Date) {
        if let activityChange = ActivityChange(buttonEvent: buttonEvent, callPhase: callPhase, receivedDate: receivedDate) {
            activityStore.apply(activityChange)

            if let toastContent = ToastContent(activityChange: activityChange) {
                toastService.show(toastContent)
            }
        }

        callPhase = callPhase.next(after: buttonEvent)
    }

    private func update(for callStatus: CallStatus?, receivedDate: Date) {
        if let activityChange = ActivityChange(callStatus: callStatus, callPhase: callPhase, receivedDate: receivedDate) {
            activityStore.apply(activityChange)
        }

        callPhase = callPhase.next(after: callStatus, receivedDate: receivedDate)
    }
}

private struct ButtonUpdate: Equatable, Sendable {

    let callStatus: CallStatus?
    let buttonEvent: ButtonEvent?
}
