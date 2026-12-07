//
//  StatusChip.swift
//  seizon
//

import SwiftUI

struct StatusChip<Icon: View>: View {

    let title: LocalizedStringResource
    let color: Color
    @ViewBuilder let icon: Icon

    var body: some View {
        HStack(spacing: 6) {
            icon
                .accessibilityHidden(true)

            Text(title)
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(color)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(color.opacity(0.14), in: .capsule)
    }
}

#Preview {
    StatusChip(title: .connectedStatus, color: .blue) {
        Image(systemName: "antenna.radiowaves.left.and.right")
    }
}
