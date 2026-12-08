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
    @State private var toastService: ToastService
    @State private var homeViewModel: HomeViewModel

    init() {
        let modelContainer = ModelContainer.activity()
        let buttonConnection = ButtonConnection()
        let toastService = ToastService()
        let activityStore = ActivityStore(modelContainer: modelContainer)
        let callService = CallService(buttonConnection: buttonConnection, activityStore: activityStore, toastService: toastService)

        self.modelContainer = modelContainer
        _buttonConnection = State(initialValue: buttonConnection)
        _callService = State(initialValue: callService)
        _toastService = State(initialValue: toastService)
        _homeViewModel = State(initialValue: HomeViewModel(buttonConnection: buttonConnection, callService: callService))
    }

    var body: some Scene {
        WindowGroup {
            RootView(homeViewModel: homeViewModel, toastService: toastService)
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
