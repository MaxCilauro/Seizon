//
//  RootView.swift
//  seizon
//

import SwiftUI

struct RootView: View {

    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                HomeView()
            }

            Tab("History", systemImage: "clock") {
                HistoryView()
            }
        }
    }
}

#Preview {
    RootView()
}
