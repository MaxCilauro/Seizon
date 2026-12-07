//
//  HistoryView+FilterButton.swift
//  seizon
//

import SwiftUI

extension HistoryView {

    struct FilterButton: View {

        let title: LocalizedStringResource
        let count: Int
        let isSelected: Bool
        let action: () -> Void

        var body: some View {
            Button(action: action) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))

                    Text(count, format: .number)
                        .font(.footnote)
                        .opacity(0.75)
                }
                .foregroundStyle(isSelected ? Color(.systemBackground) : .primary)
                .padding(.horizontal, 16)
                .frame(minHeight: 40)
            }
            .buttonStyle(.plain)
            .glassEffect(isSelected ? .regular.tint(.primary).interactive() : .regular.interactive(), in: .capsule)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
    }
}

#Preview {
    HStack {
        HistoryView.FilterButton(title: .allFilter, count: 6, isSelected: true) {}

        HistoryView.FilterButton(title: .answeredTitle, count: 2, isSelected: false) {}
    }
}
