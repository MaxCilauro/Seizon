//
//  ToastService.swift
//  seizon
//

import Foundation
import Observation

@Observable
final class ToastService {

    private(set) var currentToast: Toast?

    @ObservationIgnored private var hideTask: Task<Void, Never>?

    private static let displayDuration = Duration.seconds(4)

    func show(_ toastContent: ToastContent) {
        hideTask?.cancel()
        currentToast = Toast(content: toastContent)

        hideTask = Task { [weak self] in
            do {
                try await Task.sleep(for: Self.displayDuration)
            } catch {
                return
            }

            self?.dismiss()
        }
    }

    func dismiss() {
        hideTask?.cancel()
        hideTask = nil
        currentToast = nil
    }
}
