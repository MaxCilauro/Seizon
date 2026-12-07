//
//  RootView.swift
//  seizon
//

import SwiftUI

struct RootView: View {

    let homeViewModel: HomeViewModel

    var body: some View {
        TabView {
            Tab(.homeTitle, systemImage: "house") {
                HomeView(viewModel: homeViewModel)
            }

            Tab(.historyTitle, systemImage: "clock") {
                HistoryView()
            }
        }
    }
}

#Preview {
    let buttonConnection = ButtonConnection()

    RootView(homeViewModel: HomeViewModel(buttonConnection: buttonConnection, callService: CallService(buttonConnection: buttonConnection)))
}
