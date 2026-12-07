//
//  AmbientBackground.swift
//  seizon
//

import SwiftUI

struct AmbientBackground: View {

    var tone = AmbientTone.neutral

    @Environment(\.colorScheme) private var colorScheme

    private var glowOpacity: Double {
        colorScheme == .dark ? 0.3 : 1
    }

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)

            ambientGlow(color: tone.glowColors.topLeading, center: UnitPoint(x: 0.15, y: 0.08))
            ambientGlow(color: tone.glowColors.trailing, center: UnitPoint(x: 0.95, y: 0.30))
            ambientGlow(color: tone.glowColors.bottom, center: UnitPoint(x: 0.30, y: 0.95))
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.9), value: tone)
        .accessibilityHidden(true)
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

private extension AmbientTone {

    var glowColors: (topLeading: Color, trailing: Color, bottom: Color) {
        switch self {
        case .neutral:
            (Color(hexadecimal: 0xC9DAFF), Color(hexadecimal: 0xFFD9C7), Color(hexadecimal: 0xD8D1FF))

        case .green:
            (Color(hexadecimal: 0xB9F0CF), Color(hexadecimal: 0xD6F5C4), Color(hexadecimal: 0xC4E8FF))

        case .red:
            (Color(hexadecimal: 0xFFC9C0), Color(hexadecimal: 0xFFDDB8), Color(hexadecimal: 0xFFD1E0))
        }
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
