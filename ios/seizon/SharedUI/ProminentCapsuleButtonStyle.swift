//
//  ProminentCapsuleButtonStyle.swift
//  seizon
//

import SwiftUI

struct ProminentCapsuleButtonStyle: ButtonStyle {

    let tint: Color

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 56)
            .glassEffect(.regular.tint(tint).interactive(), in: .capsule)
            .opacity(isEnabled ? 1 : 0.42)
    }
}

extension ButtonStyle where Self == ProminentCapsuleButtonStyle {

    static func prominentCapsule(tint: Color) -> ProminentCapsuleButtonStyle {
        ProminentCapsuleButtonStyle(tint: tint)
    }
}
