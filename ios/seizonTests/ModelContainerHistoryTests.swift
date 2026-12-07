//
//  ModelContainerHistoryTests.swift
//  seizonTests
//

import Testing
import SwiftData
import Foundation

@testable import seizon

@MainActor
struct ModelContainerHistoryTests {

    @Test func damagedStoreIsReplacedWithAWorkingOne() throws {
        let storeDirectory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        let storeURL = storeDirectory.appending(path: "history.store")

        try FileManager.default.createDirectory(at: storeDirectory, withIntermediateDirectories: true)
        try Data("not a database".utf8).write(to: storeURL)

        defer {
            try? FileManager.default.removeItem(at: storeDirectory)
        }

        let modelContainer = ModelContainer.history(modelConfiguration: ModelConfiguration(url: storeURL))

        modelContainer.mainContext.insert(HistoryEntry(date: .now, kind: .buttonPressed))
        try modelContainer.mainContext.save()

        let storedEntries = try modelContainer.mainContext.fetch(FetchDescriptor<HistoryEntry>())

        #expect(modelContainer.configurations.first?.isStoredInMemoryOnly == false)
        #expect(storedEntries.count == 1)
    }
}
