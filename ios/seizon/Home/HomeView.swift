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
            .scrollDismissesKeyboard(.interactively)
            .background {
                AmbientBackground(tone: viewModel.cardState.ambientTone)
            }
            .navigationTitle(.homeTitle)
        }
    }
}

private extension HomeCardState {

    var ambientTone: AmbientTone {
        switch self {
        case .ringing:
            .green

        case .alerting:
            .red

        case .starting, .notSetUp, .bluetoothOff, .searching, .idle:
            .neutral
        }
    }
}

#Preview {
    let buttonConnection = ButtonConnection()

    HomeView(viewModel: HomeViewModel(buttonConnection: buttonConnection, callService: CallService(buttonConnection: buttonConnection)))
}
