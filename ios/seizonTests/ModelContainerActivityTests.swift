//
//  ModelContainerActivityTests.swift
//  seizonTests
//

import Testing
import SwiftData
import Foundation

@testable import seizon

@MainActor
struct ModelContainerActivityTests {

    @Test func damagedStoreIsReplacedWithAWorkingOne() throws {
        let storeDirectory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        let storeURL = storeDirectory.appending(path: "history.store")

        try FileManager.default.createDirectory(at: storeDirectory, withIntermediateDirectories: true)
        try Data("not a database".utf8).write(to: storeURL)

        defer {
            try? FileManager.default.removeItem(at: storeDirectory)
        }

        let modelContainer = ModelContainer.activity(modelConfiguration: ModelConfiguration(url: storeURL))

        modelContainer.mainContext.insert(ButtonPress(date: .now))
        try modelContainer.mainContext.save()

        let storedButtonPresses = try modelContainer.mainContext.fetch(FetchDescriptor<ButtonPress>())

        #expect(modelContainer.configurations.first?.isStoredInMemoryOnly == false)
        #expect(storedButtonPresses.count == 1)
    }
}
