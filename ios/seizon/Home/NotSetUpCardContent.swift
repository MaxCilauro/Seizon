//
//  NotSetUpCardContent.swift
//  seizon
//

import SwiftUI

struct NotSetUpCardContent: View {

    let isSetUpDisabled: Bool
    let setUpButton: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(.addYourButtonTitle)
                .font(.title2.weight(.semibold))

            Text(.addYourButtonMessage)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button(.setUpButtonAction, action: setUpButton)
                .buttonStyle(.prominentCapsule(tint: .blue))
                .disabled(isSetUpDisabled)
                .padding(.top, 6)
        }
    }
}

#Preview {
    NotSetUpCardContent(isSetUpDisabled: false) {}
        .padding()
}
