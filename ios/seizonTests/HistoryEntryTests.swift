//
//  HistoryEntryTests.swift
//  seizonTests
//

import Testing
import SwiftData
import Foundation

@testable import seizon

@MainActor
struct HistoryEntryTests {

    private let modelContainer = ModelContainer.inMemoryHistory
    private let receivedDate = Date(timeIntervalSinceReferenceDate: 1_000)

    private let activeCall = ActiveCall(
        requestDate: Date(timeIntervalSinceReferenceDate: 100),
        windowMinutes: 15,
        windowEndDate: Date(timeIntervalSinceReferenceDate: 1_000)
    )

    @Test func answeredRowIsPlacedAtTheRequestTime() throws {
        let answeredEvent = try #require(buttonEvent(type: 0x01, responseSeconds: 130))

        let historyEntry = try #require(HistoryEntry(buttonEvent: answeredEvent, callPhase: .inCall(activeCall, .ringing), receivedDate: receivedDate))

        #expect(historyEntry.kind == .answered)
        #expect(historyEntry.date == receivedDate.addingTimeInterval(-130))
        #expect(historyEntry.responseSeconds == 130)
    }

    @Test func pressedRowIsPlacedAtTheArrivalTime() throws {
        let pressedEvent = try #require(buttonEvent(type: 0x02, responseSeconds: 0))

        let historyEntry = try #require(HistoryEntry(buttonEvent: pressedEvent, callPhase: .idle, receivedDate: receivedDate))

        #expect(historyEntry.kind == .buttonPressed)
        #expect(historyEntry.date == receivedDate)
    }

    @Test func pressedDuringTheAlertIsAnsweredLate() throws {
        let pressedEvent = try #require(buttonEvent(type: 0x02, responseSeconds: 0))

        let historyEntry = try #require(HistoryEntry(buttonEvent: pressedEvent, callPhase: .inCall(activeCall, .alerting), receivedDate: receivedDate))

        #expect(historyEntry.kind == .answeredLate)
        #expect(historyEntry.date == receivedDate)
        #expect(historyEntry.windowMinutes == 15)
        #expect(historyEntry.responseSeconds == 900)
    }

    @Test(arguments: [(UInt8(0x03), HistoryEntryKind.expired), (0x04, .cancelled)])
    func callRowUsesTheRingingCall(eventType: UInt8, expectedKind: HistoryEntryKind) throws {
        let callEvent = try #require(buttonEvent(type: eventType, responseSeconds: 0))

        let historyEntry = try #require(HistoryEntry(buttonEvent: callEvent, callPhase: .inCall(activeCall, .ringing), receivedDate: receivedDate))

        #expect(historyEntry.kind == expectedKind)
        #expect(historyEntry.date == activeCall.requestDate)
        #expect(historyEntry.windowMinutes == 15)
        #expect(historyEntry.endedByConnectionLoss == false)
    }

    @Test(arguments: [UInt8(0x03), 0x04])
    func callRowWithoutARingingCallIsIgnored(eventType: UInt8) throws {
        let callEvent = try #require(buttonEvent(type: eventType, responseSeconds: 0))

        for callPhase in [CallPhase.idle, .waitingForButton, .inCall(activeCall, .alerting)] {
            #expect(HistoryEntry(buttonEvent: callEvent, callPhase: callPhase, receivedDate: receivedDate) == nil)
        }
    }

    @Test func connectionLossWhileRingingIsACancelledRow() throws {
        let historyEntry = try #require(HistoryEntry(callStatus: nil, callPhase: .inCall(activeCall, .ringing), receivedDate: receivedDate))

        #expect(historyEntry.kind == .cancelled)
        #expect(historyEntry.date == activeCall.requestDate)
        #expect(historyEntry.windowMinutes == 15)
        #expect(historyEntry.endedByConnectionLoss)
    }

    @Test func connectionLossDuringTheAlertIsAnAlertStoppedRow() throws {
        let historyEntry = try #require(HistoryEntry(callStatus: nil, callPhase: .inCall(activeCall, .alerting), receivedDate: receivedDate))

        #expect(historyEntry.kind == .alertStopped)
        #expect(historyEntry.date == receivedDate)
        #expect(historyEntry.windowMinutes == 15)
        #expect(historyEntry.endedByConnectionLoss)
    }

    @Test func idleStatusDuringTheAlertIsAnAlertStoppedRow() throws {
        let idleStatus = try #require(callStatus(state: 0))

        let historyEntry = try #require(HistoryEntry(callStatus: idleStatus, callPhase: .inCall(activeCall, .alerting), receivedDate: receivedDate))

        #expect(historyEntry.kind == .alertStopped)
        #expect(historyEntry.date == receivedDate)
        #expect(historyEntry.windowMinutes == 15)
        #expect(historyEntry.endedByConnectionLoss == false)
    }

    @Test func otherStatusChangesRecordNothing() throws {
        let idleStatus = try #require(callStatus(state: 0))
        let ringingStatus = try #require(callStatus(state: 1))
        let alertingStatus = try #require(callStatus(state: 2))

        let statusChanges: [(CallStatus?, CallPhase)] = [
            (nil, .idle),
            (nil, .waitingForButton),
            (idleStatus, .idle),
            (idleStatus, .waitingForButton),
            (idleStatus, .inCall(activeCall, .ringing)),
            (ringingStatus, .idle),
            (alertingStatus, .inCall(activeCall, .ringing)),
        ]

        for (callStatus, callPhase) in statusChanges {
            #expect(HistoryEntry(callStatus: callStatus, callPhase: callPhase, receivedDate: receivedDate) == nil)
        }
    }

    private func buttonEvent(type: UInt8, responseSeconds: UInt16) -> ButtonEvent? {
        ButtonEvent(data: Data([type, 0x01, UInt8(responseSeconds & 0xFF), UInt8(responseSeconds >> 8)]))
    }

    private func callStatus(state: UInt8) -> CallStatus? {
        CallStatus(data: Data([state, 0x00, 0x00]))
    }
}
