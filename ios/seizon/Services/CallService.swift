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
    private let historyStore: HistoryStore

    init(buttonConnection: ButtonConnection, historyStore: HistoryStore) {
        self.buttonConnection = buttonConnection
        self.historyStore = historyStore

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
        if let historyEntry = HistoryEntry(buttonEvent: buttonEvent, callPhase: callPhase, receivedDate: receivedDate) {
            historyStore.add(historyEntry)
        }

        callPhase = callPhase.next(after: buttonEvent)
    }

    private func update(for callStatus: CallStatus?, receivedDate: Date) {
        if let historyEntry = HistoryEntry(callStatus: callStatus, callPhase: callPhase, receivedDate: receivedDate) {
            historyStore.add(historyEntry)
        }

        callPhase = callPhase.next(after: callStatus, receivedDate: receivedDate)
    }
}

private struct ButtonUpdate: Equatable, Sendable {

    let callStatus: CallStatus?
    let buttonEvent: ButtonEvent?
}
