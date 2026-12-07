//
//  HistoryStore.swift
//  seizon
//

import SwiftData

final class HistoryStore {

    private let modelContainer: ModelContainer

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    func add(_ historyEntry: HistoryEntry) {
        modelContainer.mainContext.insert(historyEntry)
        try? modelContainer.mainContext.save()
    }
}
