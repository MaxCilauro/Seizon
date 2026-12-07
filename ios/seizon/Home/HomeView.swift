//
//  HomeView.swift
//  seizon
//

import SwiftUI

struct HomeView: View {

    let viewModel: HomeViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ButtonCard(viewModel: viewModel)
                }
                .padding(.horizontal, 16)
            }
            .background {
                AmbientBackground()
            }
            .navigationTitle(.homeTitle)
        }
    }
}

#Preview {
    HomeView(viewModel: HomeViewModel(buttonConnection: ButtonConnection()))
}
