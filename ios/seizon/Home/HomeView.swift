//
//  HomeView.swift
//  seizon
//

import SwiftUI
import SwiftData

struct HomeView: View {

    let viewModel: HomeViewModel

    private var lastPressDate: Date? {
        newestButtonPresses.first?.date
    }

    @Query(.newestButtonPress)
    private var newestButtonPresses: [ButtonPress]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ButtonCard(viewModel: viewModel)

                    if let lastPressDate {
                        TimelineView(.everyMidnight) { _ in
                            Text(.lastPressMessage(lastPressDate.relativeDayAndTime))
                        }
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                    }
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
    HomeView(viewModel: .preview)
        .modelContainer(.inMemoryActivity)
}
