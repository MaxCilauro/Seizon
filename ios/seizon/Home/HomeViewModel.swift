//
//  HomeViewModel.swift
//  seizon
//

import Observation
import CoreBluetooth

@Observable
final class HomeViewModel {

    private(set) var isShowingPicker = false

    var windowMinutesText = String(ResponseWindow.defaultMinutes)

    var isWindowMinutesValid: Bool {
        windowMinutes != nil
    }

    var cardState: HomeCardState {
        guard buttonConnection.isAccessorySessionActivated else {
            return .starting
        }

        guard buttonConnection.isButtonAdded else {
            return .notSetUp
        }

        guard buttonConnection.availability != .poweredOff else {
            return .bluetoothOff
        }

        guard let callStatus = buttonConnection.callStatus else {
            return .searching
        }

        switch (callStatus.state, callService.activeCall) {
        case (.idle, _):
            return .idle

        case (.ringing, let activeCall?):
            return .ringing(windowEndDate: activeCall.windowEndDate, windowMinutes: activeCall.windowMinutes)

        case (.alerting, let activeCall?):
            return .alerting(windowEndDate: activeCall.windowEndDate, windowMinutes: activeCall.windowMinutes)

        case (.ringing, nil), (.alerting, nil):
            return .searching
        }
    }

    private var windowMinutes: Int? {
        ResponseWindow.minutes(fromText: windowMinutesText)
    }

    private let buttonConnection: ButtonConnection
    private let callService: CallService

    init(buttonConnection: ButtonConnection, callService: CallService) {
        self.buttonConnection = buttonConnection
        self.callService = callService
    }

    func setUpButton() {
        guard !isShowingPicker else {
            return
        }

        isShowingPicker = true

        Task {
            try? await buttonConnection.setUpButton()
            isShowingPicker = false
        }
    }

    func requestPress() {
        guard let windowMinutes else {
            return
        }

        callService.requestPress(windowMinutes: windowMinutes)
    }

    func cancelCall() {
        callService.cancelOrStopAlert()
    }

    func stopAlert() {
        callService.cancelOrStopAlert()
    }
}
