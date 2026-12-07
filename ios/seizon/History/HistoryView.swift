//
//  HistoryView.swift
//  seizon
//

import SwiftUI

struct HistoryView: View {

    var body: some View {
        NavigationStack {
            ScrollView {
                Text("No activity yet.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 120)
            }
            .background {
                AmbientBackground()
            }
            .navigationTitle("History")
        }
    }
}

#Preview {
    HistoryView()
}
