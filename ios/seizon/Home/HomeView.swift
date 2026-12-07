//
//  HomeView.swift
//  seizon
//

import SwiftUI

struct HomeView: View {

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ButtonCard()
                }
                .padding(.horizontal, 16)
            }
            .background {
                AmbientBackground()
            }
            .navigationTitle("Home")
        }
    }
}

#Preview {
    HomeView()
}
