//
//  AmbientBackground.swift
//  seizon
//

import SwiftUI

struct AmbientBackground: View {

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)

            ambientGlow(color: Color(hexadecimal: 0xC9DAFF), center: UnitPoint(x: 0.15, y: 0.08))
            ambientGlow(color: Color(hexadecimal: 0xFFD9C7), center: UnitPoint(x: 0.95, y: 0.30))
            ambientGlow(color: Color(hexadecimal: 0xD8D1FF), center: UnitPoint(x: 0.30, y: 0.95))
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var glowOpacity: Double {
        colorScheme == .dark ? 0.3 : 1
    }

    private func ambientGlow(color: Color, center: UnitPoint) -> some View {
        EllipticalGradient(
            colors: [color.opacity(glowOpacity), .clear],
            center: center,
            startRadiusFraction: 0,
            endRadiusFraction: 0.5
        )
    }
}

private extension Color {

    init(hexadecimal: UInt32) {
        self.init(
            red: Double((hexadecimal >> 16) & 0xFF) / 255,
            green: Double((hexadecimal >> 8) & 0xFF) / 255,
            blue: Double(hexadecimal & 0xFF) / 255
        )
    }
}

#Preview {
    AmbientBackground()
}
