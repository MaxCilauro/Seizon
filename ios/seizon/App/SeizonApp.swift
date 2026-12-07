//
//  SeizonApp.swift
//  seizon
//

import SwiftUI

@main
struct SeizonApp: App {

    @Environment(\.scenePhase) private var scenePhase

    @State private var buttonConnection: ButtonConnection
    @State private var callService: CallService
    @State private var homeViewModel: HomeViewModel

    init() {
        let buttonConnection = ButtonConnection()
        let callService = CallService(buttonConnection: buttonConnection)

        _buttonConnection = State(initialValue: buttonConnection)
        _callService = State(initialValue: callService)
        _homeViewModel = State(initialValue: HomeViewModel(buttonConnection: buttonConnection, callService: callService))
    }

    var body: some Scene {
        WindowGroup {
            RootView(homeViewModel: homeViewModel)
        }
        .onChange(of: scenePhase, initial: true) {
            switch scenePhase {
            case .active:
                buttonConnection.enterForeground()

            case .background:
                buttonConnection.enterBackground()

            default:
                break
            }
        }
    }
}
