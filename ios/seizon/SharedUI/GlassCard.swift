//
//  GlassCard.swift
//  seizon
//

import SwiftUI

extension View {

    func glassCard(tint: Color? = nil) -> some View {
        self
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular.tint(tint?.opacity(0.18)), in: .rect(cornerRadius: 32, style: .continuous))
    }
}
