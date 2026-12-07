//
//  HomeViewModel.swift
//  seizon
//

import Observation
import CoreBluetooth

@Observable
final class HomeViewModel {

    private(set) var isShowingPicker = false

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

        guard buttonConnection.callStatus != nil else {
            return .searching
        }

        return .idle
    }

    private let buttonConnection: ButtonConnection

    init(buttonConnection: ButtonConnection) {
        self.buttonConnection = buttonConnection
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
}
