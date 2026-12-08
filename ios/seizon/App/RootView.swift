//
//  RootView.swift
//  seizon
//

import SwiftUI
import SwiftData

struct RootView: View {

    let homeViewModel: HomeViewModel
    let toastService: ToastService

    var body: some View {
        TabView {
            Tab(.homeTitle, systemImage: "house") {
                HomeView(viewModel: homeViewModel)
                    .toasts(from: toastService)
            }

            Tab(.historyTitle, systemImage: "clock") {
                HistoryView()
                    .toasts(from: toastService)
            }
        }
    }
}

#Preview {
    RootView(homeViewModel: .preview, toastService: ToastService())
        .modelContainer(.inMemoryActivity)
}
