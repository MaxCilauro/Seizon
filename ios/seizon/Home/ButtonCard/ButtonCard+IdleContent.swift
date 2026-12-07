//
//  ButtonCard+IdleContent.swift
//  seizon
//

import SwiftUI

extension ButtonCard {

    struct IdleContent: View {

        @Binding var windowMinutesText: String

        let isWindowMinutesValid: Bool
        let requestPress: () -> Void

        @FocusState private var isWindowFieldFocused: Bool

        var body: some View {
            VStack(alignment: .leading, spacing: 10) {
                Text(.responseWindowLabel)
                    .font(.subheadline.weight(.semibold))
                    .padding(.leading, 4)

                TextField(text: $windowMinutesText) {
                    Text(.responseWindowLabel)
                }
                .keyboardType(.numberPad)
                .focused($isWindowFieldFocused)
                .font(.title2.weight(.semibold))
                .padding(.horizontal, 18)
                .frame(minHeight: 52)
                .background(.background.opacity(0.55), in: .rect(cornerRadius: 18, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(isWindowMinutesValid ? Color.primary.opacity(0.1) : .red)
                }

                Group {
                    if isWindowMinutesValid {
                        Text(.responseWindowHelp)
                            .foregroundStyle(.secondary)
                    } else {
                        Label(.responseWindowInvalidMessage, systemImage: "exclamationmark.circle")
                            .foregroundStyle(.red)
                    }
                }
                .font(.footnote)
                .padding(.leading, 4)

                Button(.requestPressAction) {
                    isWindowFieldFocused = false
                    requestPress()
                }
                .buttonStyle(.prominentCapsule(tint: .blue))
                .disabled(!isWindowMinutesValid)
                .padding(.top, 6)
            }
        }
    }
}

#Preview {
    @Previewable @State var windowMinutesText = "15"

    ButtonCard.IdleContent(
        windowMinutesText: $windowMinutesText,
        isWindowMinutesValid: ResponseWindow.minutes(fromText: windowMinutesText) != nil
    ) {}
        .padding()
}
