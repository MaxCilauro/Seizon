//
//  ActivityStore.swift
//  seizon
//

import SwiftData
import Foundation

final class ActivityStore {

    private let modelContainer: ModelContainer

    private var modelContext: ModelContext {
        modelContainer.mainContext
    }

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    func apply(_ activityChange: ActivityChange) {
        switch activityChange {
        case .callAnswered(let requestDate, let windowMinutes, let pressDate):
            let buttonPress = ButtonPress(date: pressDate)
            let call = Call(requestDate: requestDate, windowMinutes: windowMinutes, outcome: .answered)

            modelContext.insert(buttonPress)
            modelContext.insert(call)
            call.answeringPress = buttonPress

        case .callExpired(let requestDate, let windowMinutes):
            modelContext.insert(Call(requestDate: requestDate, windowMinutes: windowMinutes, outcome: .expired))

        case .callCancelled(let requestDate, let windowMinutes, let reason):
            modelContext.insert(Call(requestDate: requestDate, windowMinutes: windowMinutes, outcome: .cancelled(reason: reason)))

        case .alertAnswered(_, let pressDate):
            let buttonPress = ButtonPress(date: pressDate)

            modelContext.insert(buttonPress)

            if let alertingCall = newestAlertingCall() {
                alertingCall.outcome = .answeredLate
                alertingCall.answeringPress = buttonPress
            }

        case .alertStopped(let stopDate, let reason):
            newestAlertingCall()?.outcome = .alertStopped(stopDate: stopDate, reason: reason)

        case .buttonPressed(let pressDate):
            modelContext.insert(ButtonPress(date: pressDate))
        }

        try? modelContext.save()
    }

    private func newestAlertingCall() -> Call? {
        var fetchDescriptor = FetchDescriptor<Call>(sortBy: [SortDescriptor(\.requestDate, order: .reverse)])

        fetchDescriptor.fetchLimit = 1

        guard let newestCall = try? modelContext.fetch(fetchDescriptor).first, newestCall.outcome == .expired else {
            return nil
        }

        return newestCall
    }
}
