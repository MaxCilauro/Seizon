//
//  HistoryView.swift
//  seizon
//

import SwiftUI

struct HistoryView: View {

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(.noActivityYetMessage)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 120)
            }
            .background {
                AmbientBackground()
            }
            .navigationTitle(.historyTitle)
        }
    }
}

#Preview {
    HistoryView()
}
