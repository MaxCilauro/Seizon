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

        switch callService.callPhase {
        case .waitingForButton:
            return .searching

        case .idle:
            return .idle

        case .inCall(let activeCall, .ringing):
            return .ringing(activeCall)

        case .inCall(let activeCall, .alerting):
            return .alerting(activeCall)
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

extension HomeViewModel {

    static var preview: HomeViewModel {
        let buttonConnection = ButtonConnection()
        let activityStore = ActivityStore(modelContainer: .inMemoryActivity)

        return HomeViewModel(
            buttonConnection: buttonConnection,
            callService: CallService(
                buttonConnection: buttonConnection,
                activityStore: activityStore,
                toastService: ToastService()
            )
        )
    }
}
