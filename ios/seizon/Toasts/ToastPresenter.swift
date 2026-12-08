//
//  ToastPresenter.swift
//  seizon
//

import SwiftUI

struct ToastPresenter: ViewModifier {

    let toastService: ToastService

    @State private var isOnScreen = false

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                ZStack {
                    if let currentToast = toastService.currentToast {
                        ToastCapsule(content: currentToast.content) {
                            toastService.dismiss()
                        }
                        .id(currentToast.id)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .animation(.spring(duration: 0.35), value: toastService.currentToast)
            }
            .sensoryFeedback(trigger: toastService.currentToast) { _, newToast in
                isOnScreen ? newToast?.content.sensoryFeedback : nil
            }
            .onAppear {
                isOnScreen = true
            }
            .onDisappear {
                isOnScreen = false
            }
    }
}

extension View {

    func toasts(from toastService: ToastService) -> some View {
        modifier(ToastPresenter(toastService: toastService))
    }
}

private extension ToastContent {

    var sensoryFeedback: SensoryFeedback {
        switch self {
        case .answered, .answeredLate:
            .success

        case .buttonPressed:
            .impact
        }
    }
}
