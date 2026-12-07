//
//  SeizonApp.swift
//  seizon
//

import SwiftUI

@main
struct SeizonApp: App {

    @Environment(\.scenePhase) private var scenePhase

    @State private var buttonConnection: ButtonConnection
    @State private var homeViewModel: HomeViewModel

    init() {
        let buttonConnection = ButtonConnection()

        _buttonConnection = State(initialValue: buttonConnection)
        _homeViewModel = State(initialValue: HomeViewModel(buttonConnection: buttonConnection))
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
