//
//  ButtonCard+Content.swift
//  seizon
//

import SwiftUI

extension ButtonCard {

    struct Content: View {

        @Bindable var viewModel: HomeViewModel

        var body: some View {
            switch viewModel.cardState {
            case .starting:
                ProgressView()
                    .frame(maxWidth: .infinity)

            case .notSetUp:
                NotSetUpContent(isSetUpDisabled: viewModel.isShowingPicker) {
                    viewModel.setUpButton()
                }

            case .bluetoothOff:
                Label(.turnOnBluetoothMessage, systemImage: "antenna.radiowaves.left.and.right.slash")

            case .searching:
                Text(.lookingForYourButtonMessage)

            case .idle:
                IdleContent(
                    windowMinutesText: $viewModel.windowMinutesText,
                    isWindowMinutesValid: viewModel.isWindowMinutesValid
                ) {
                    viewModel.requestPress()
                }

            case .ringing(let windowEndDate, let windowMinutes):
                RingingContent(windowEndDate: windowEndDate, windowMinutes: windowMinutes) {
                    viewModel.cancelCall()
                }

            case .alerting(let windowEndDate, let windowMinutes):
                AlertContent(windowEndDate: windowEndDate, windowMinutes: windowMinutes) {
                    viewModel.stopAlert()
                }
            }
        }
    }
}

#Preview {
    let buttonConnection = ButtonConnection()

    ButtonCard.Content(viewModel: HomeViewModel(buttonConnection: buttonConnection, callService: CallService(buttonConnection: buttonConnection)))
        .padding()
}
