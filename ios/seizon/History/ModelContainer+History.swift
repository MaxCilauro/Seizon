//
//  ModelContainer+History.swift
//  seizon
//

import SwiftData
import Foundation

extension ModelContainer {

    static var inMemoryHistory: ModelContainer {
        try! ModelContainer(for: HistoryEntry.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    static func history(modelConfiguration: ModelConfiguration = ModelConfiguration()) -> ModelContainer {
        if let modelContainer = try? ModelContainer(for: HistoryEntry.self, configurations: modelConfiguration) {
            return modelContainer
        }

        deleteStoreFiles(at: modelConfiguration.url)

        if let modelContainer = try? ModelContainer(for: HistoryEntry.self, configurations: modelConfiguration) {
            return modelContainer
        }

        return .inMemoryHistory
    }

    private static func deleteStoreFiles(at storeURL: URL) {
        let storePath = storeURL.path(percentEncoded: false)

        for fileSuffix in ["", "-shm", "-wal"] {
            try? FileManager.default.removeItem(at: URL(filePath: storePath + fileSuffix))
        }
    }
}
