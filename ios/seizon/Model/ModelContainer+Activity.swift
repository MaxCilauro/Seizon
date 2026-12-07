//
//  ModelContainer+Activity.swift
//  seizon
//

import SwiftData
import Foundation

extension ModelContainer {

    static var inMemoryActivity: ModelContainer {
        try! ModelContainer(for: activitySchema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    private static var activitySchema: Schema {
        Schema([Call.self, ButtonPress.self])
    }

    static func activity(modelConfiguration: ModelConfiguration = ModelConfiguration()) -> ModelContainer {
        if let modelContainer = try? ModelContainer(for: activitySchema, configurations: modelConfiguration) {
            return modelContainer
        }

        deleteStoreFiles(at: modelConfiguration.url)

        if let modelContainer = try? ModelContainer(for: activitySchema, configurations: modelConfiguration) {
            return modelContainer
        }

        return .inMemoryActivity
    }

    private static func deleteStoreFiles(at storeURL: URL) {
        let storePath = storeURL.path(percentEncoded: false)

        for fileSuffix in ["", "-shm", "-wal"] {
            try? FileManager.default.removeItem(at: URL(filePath: storePath + fileSuffix))
        }
    }
}
