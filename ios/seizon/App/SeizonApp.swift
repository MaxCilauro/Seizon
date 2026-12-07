//
//  SeizonApp.swift
//  seizon
//

import SwiftUI
import SwiftData

@main
struct SeizonApp: App {

    @Environment(\.scenePhase) private var scenePhase

    private let modelContainer: ModelContainer

    @State private var buttonConnection: ButtonConnection
    @State private var callService: CallService
    @State private var homeViewModel: HomeViewModel

    init() {
        let modelContainer = ModelContainer.activity()
        let buttonConnection = ButtonConnection()
        let activityStore = ActivityStore(modelContainer: modelContainer)
        let callService = CallService(buttonConnection: buttonConnection, activityStore: activityStore)

        self.modelContainer = modelContainer
        _buttonConnection = State(initialValue: buttonConnection)
        _callService = State(initialValue: callService)
        _homeViewModel = State(initialValue: HomeViewModel(buttonConnection: buttonConnection, callService: callService))
    }

    var body: some Scene {
        WindowGroup {
            RootView(homeViewModel: homeViewModel)
        }
        .modelContainer(modelContainer)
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
