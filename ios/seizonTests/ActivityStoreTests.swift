//
//  ActivityStoreTests.swift
//  seizonTests
//

import Testing
import SwiftData
import Foundation

@testable import seizon

@MainActor
struct ActivityStoreTests {

    private let modelContainer = ModelContainer.inMemoryActivity
    private let requestDate = Date(timeIntervalSinceReferenceDate: 100)
    private let pressDate = Date(timeIntervalSinceReferenceDate: 230)

    private var activityStore: ActivityStore {
        ActivityStore(modelContainer: modelContainer)
    }

    @Test func answeredCallIsStoredWithItsPress() throws {
        activityStore.apply(.callAnswered(requestDate: requestDate, windowMinutes: 15, pressDate: pressDate))

        let call = try #require(try storedCalls().first)

        #expect(call.requestDate == requestDate)
        #expect(call.windowMinutes == 15)
        #expect(call.outcome == .answered)
        #expect(call.answeringPress?.date == pressDate)
        #expect(try storedButtonPresses().count == 1)
    }

    @Test func cancelledCallKeepsItsReason() throws {
        activityStore.apply(.callCancelled(requestDate: requestDate, windowMinutes: 15, reason: .connectionLost))

        let call = try #require(try storedCalls().first)

        #expect(call.outcome == .cancelled(reason: .connectionLost))
        #expect(call.answeringPress == nil)
    }

    @Test func alertAnsweredUpdatesTheExpiredCall() throws {
        activityStore.apply(.callExpired(requestDate: requestDate, windowMinutes: 15))
        activityStore.apply(.alertAnswered(requestDate: requestDate, pressDate: pressDate))

        let call = try #require(try storedCalls().first)

        #expect(try storedCalls().count == 1)
        #expect(call.outcome == .answeredLate)
        #expect(call.answeringPress?.date == pressDate)
    }

    @Test func alertStoppedUpdatesTheExpiredCall() throws {
        activityStore.apply(.callExpired(requestDate: requestDate, windowMinutes: 15))
        activityStore.apply(.alertStopped(stopDate: pressDate, reason: .fromTheApp))

        let call = try #require(try storedCalls().first)

        #expect(call.outcome == .alertStopped(stopDate: pressDate, reason: .fromTheApp))
    }

    @Test func alertStoppedWithoutAnExpiredCallChangesNothing() throws {
        activityStore.apply(.callCancelled(requestDate: requestDate, windowMinutes: 15, reason: .fromTheApp))
        activityStore.apply(.alertStopped(stopDate: pressDate, reason: .fromTheApp))

        let call = try #require(try storedCalls().first)

        #expect(call.outcome == .cancelled(reason: .fromTheApp))
    }

    @Test func buttonPressIsStoredWithoutACall() throws {
        activityStore.apply(.buttonPressed(pressDate: pressDate))

        let buttonPress = try #require(try storedButtonPresses().first)

        #expect(buttonPress.date == pressDate)
        #expect(buttonPress.answeredCall == nil)
        #expect(try storedCalls().isEmpty)
    }

    @Test func newestButtonPressIsTheLatestOne() throws {
        activityStore.apply(.buttonPressed(pressDate: requestDate))
        activityStore.apply(.callAnswered(requestDate: requestDate, windowMinutes: 15, pressDate: pressDate))

        let newestButtonPresses = try ModelContext(modelContainer).fetch(.newestButtonPress)

        #expect(newestButtonPresses.map(\.date) == [pressDate])
    }

    private func storedCalls() throws -> [Call] {
        try ModelContext(modelContainer).fetch(FetchDescriptor<Call>())
    }

    private func storedButtonPresses() throws -> [ButtonPress] {
        try ModelContext(modelContainer).fetch(FetchDescriptor<ButtonPress>())
    }
}
