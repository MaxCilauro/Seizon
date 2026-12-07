//
//  HistoryRowTests.swift
//  seizonTests
//

import Testing
import SwiftData
import Foundation

@testable import seizon

@MainActor
struct HistoryRowTests {

    private let modelContainer = ModelContainer.inMemoryActivity
    private let requestDate = Date(timeIntervalSinceReferenceDate: 100)
    private let pressDate = Date(timeIntervalSinceReferenceDate: 230)

    @Test func answeredCallIsOneRowAtTheRequestTime() {
        let call = insertedCall(outcome: .answered, answeringPressDate: pressDate)

        let historyRows = HistoryRow.rows(calls: [call], buttonPresses: [call.answeringPress].compactMap { $0 })

        #expect(historyRows.map(\.date) == [requestDate])
        #expect(historyRows.map(\.content) == [.answered(responseSeconds: 130)])
    }

    @Test func cancelledCallIsOneRowAtTheRequestTime() {
        let call = insertedCall(outcome: .cancelled(reason: .connectionLost))

        let historyRows = HistoryRow.rows(calls: [call], buttonPresses: [])

        #expect(historyRows.map(\.date) == [requestDate])
        #expect(historyRows.map(\.content) == [.cancelled(windowMinutes: 15, reason: .connectionLost)])
    }

    @Test func lateAnswerIsExpiredThenAnsweredLateNewestFirst() {
        let call = insertedCall(outcome: .answeredLate, answeringPressDate: pressDate)

        let historyRows = HistoryRow.rows(calls: [call], buttonPresses: [call.answeringPress].compactMap { $0 })

        #expect(historyRows.map(\.date) == [pressDate, requestDate])
        #expect(historyRows.map(\.content) == [.answeredLate(secondsSinceRequest: 130), .expired(windowMinutes: 15)])
    }

    @Test func stoppedAlertIsExpiredThenAlertStopped() {
        let call = insertedCall(outcome: .alertStopped(stopDate: pressDate, reason: .fromTheApp))

        let historyRows = HistoryRow.rows(calls: [call], buttonPresses: [])

        #expect(historyRows.map(\.date) == [pressDate, requestDate])
        #expect(historyRows.map(\.content) == [.alertStopped(reason: .fromTheApp), .expired(windowMinutes: 15)])
    }

    @Test func onlyPressesOutsideACallAreButtonPressedRows() {
        let call = insertedCall(outcome: .answered, answeringPressDate: pressDate)
        let outsidePress = ButtonPress(date: Date(timeIntervalSinceReferenceDate: 500))

        modelContainer.mainContext.insert(outsidePress)

        let buttonPresses = [call.answeringPress, outsidePress].compactMap { $0 }
        let historyRows = HistoryRow.rows(calls: [call], buttonPresses: buttonPresses)

        #expect(historyRows.map(\.content) == [.buttonPressed, .answered(responseSeconds: 130)])
    }

    private func insertedCall(outcome: CallOutcome, answeringPressDate: Date? = nil) -> Call {
        let call = Call(requestDate: requestDate, windowMinutes: 15, outcome: outcome)

        modelContainer.mainContext.insert(call)

        if let answeringPressDate {
            let answeringPress = ButtonPress(date: answeringPressDate)

            modelContainer.mainContext.insert(answeringPress)
            call.answeringPress = answeringPress
        }

        return call
    }
}
