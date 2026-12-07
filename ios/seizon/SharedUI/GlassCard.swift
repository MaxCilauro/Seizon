//
//  GlassCard.swift
//  seizon
//

import SwiftUI

extension View {

    func glassCard() -> some View {
        self
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: .rect(cornerRadius: 32, style: .continuous))
    }
}
