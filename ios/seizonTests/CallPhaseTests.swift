//
//  CallPhaseTests.swift
//  seizonTests
//

import Testing
import Foundation

@testable import seizon

@MainActor
struct CallPhaseTests {

    private let receivedDate = Date(timeIntervalSinceReferenceDate: 0)

    private let ringingCall = ActiveCall(
        requestDate: Date(timeIntervalSinceReferenceDate: 0),
        windowMinutes: 15,
        windowEndDate: Date(timeIntervalSinceReferenceDate: 900)
    )

    @Test func noStatusMeansWaitingForButton() {
        #expect(CallPhase.inCall(ringingCall, .ringing).next(after: nil, receivedDate: receivedDate) == .waitingForButton)
    }

    @Test func idleStatusEndsTheCall() throws {
        let idleStatus = try #require(callStatus(state: 0, remainingSeconds: 0))

        #expect(CallPhase.inCall(ringingCall, .alerting).next(after: idleStatus, receivedDate: receivedDate) == .idle)
    }

    @Test func ringingStatusBuildsTheCallFromTheRemainingSeconds() throws {
        let ringingStatus = try #require(callStatus(state: 1, remainingSeconds: 900))

        #expect(CallPhase.idle.next(after: ringingStatus, receivedDate: receivedDate) == .inCall(ringingCall, .ringing))
    }

    @Test func ringingStatusRoundsAPartialMinuteUp() throws {
        let ringingStatus = try #require(callStatus(state: 1, remainingSeconds: 899))

        let expectedCall = ActiveCall(
            requestDate: receivedDate.addingTimeInterval(-1),
            windowMinutes: 15,
            windowEndDate: receivedDate.addingTimeInterval(899)
        )

        #expect(CallPhase.idle.next(after: ringingStatus, receivedDate: receivedDate) == .inCall(expectedCall, .ringing))
    }

    @Test func alertingStatusKeepsTheRingingCall() throws {
        let alertingStatus = try #require(callStatus(state: 2, remainingSeconds: 0))

        let laterDate = receivedDate.addingTimeInterval(900)

        #expect(CallPhase.inCall(ringingCall, .ringing).next(after: alertingStatus, receivedDate: laterDate) == .inCall(ringingCall, .alerting))
    }

    @Test(arguments: [CallPhase.idle, .waitingForButton])
    func alertingStatusWithoutACallIsIgnored(callPhase: CallPhase) throws {
        let alertingStatus = try #require(callStatus(state: 2, remainingSeconds: 0))

        #expect(callPhase.next(after: alertingStatus, receivedDate: receivedDate) == callPhase)
    }

    private func callStatus(state: UInt8, remainingSeconds: UInt16) -> CallStatus? {
        CallStatus(data: Data([state, UInt8(remainingSeconds & 0xFF), UInt8(remainingSeconds >> 8)]))
    }
}
