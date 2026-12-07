//
//  RootView.swift
//  seizon
//

import SwiftUI
import SwiftData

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
    RootView(homeViewModel: .preview)
        .modelContainer(for: HistoryEntry.self, inMemory: true)
}
