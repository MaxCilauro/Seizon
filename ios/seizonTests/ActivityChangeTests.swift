//
//  ActivityChangeTests.swift
//  seizonTests
//

import Testing
import Foundation

@testable import seizon

@MainActor
struct ActivityChangeTests {

    private let receivedDate = Date(timeIntervalSinceReferenceDate: 1_000)

    private let activeCall = ActiveCall(
        requestDate: Date(timeIntervalSinceReferenceDate: 100),
        windowMinutes: 15,
        windowEndDate: Date(timeIntervalSinceReferenceDate: 1_000)
    )

    @Test func answeredEventAnswersTheRingingCall() throws {
        let answeredEvent = try #require(buttonEvent(type: 0x01, responseSeconds: 130))

        let activityChange = ActivityChange(buttonEvent: answeredEvent, callPhase: .inCall(activeCall, .ringing), receivedDate: receivedDate)

        #expect(activityChange == .callAnswered(requestDate: receivedDate.addingTimeInterval(-130), windowMinutes: 15, pressDate: receivedDate))
    }

    @Test func pressedEventDuringTheAlertAnswersTheAlert() throws {
        let pressedEvent = try #require(buttonEvent(type: 0x02, responseSeconds: 0))

        let activityChange = ActivityChange(buttonEvent: pressedEvent, callPhase: .inCall(activeCall, .alerting), receivedDate: receivedDate)

        #expect(activityChange == .alertAnswered(requestDate: activeCall.requestDate, pressDate: receivedDate))
    }

    @Test(arguments: [UInt8(0x01), 0x02])
    func pressOutsideACallIsAButtonPress(eventType: UInt8) throws {
        let event = try #require(buttonEvent(type: eventType, responseSeconds: 0))

        for callPhase in [CallPhase.idle, .waitingForButton] {
            #expect(ActivityChange(buttonEvent: event, callPhase: callPhase, receivedDate: receivedDate) == .buttonPressed(pressDate: receivedDate))
        }
    }

    @Test func expiredEventEndsTheRingingCall() throws {
        let expiredEvent = try #require(buttonEvent(type: 0x03, responseSeconds: 0))

        let activityChange = ActivityChange(buttonEvent: expiredEvent, callPhase: .inCall(activeCall, .ringing), receivedDate: receivedDate)

        #expect(activityChange == .callExpired(requestDate: activeCall.requestDate, windowMinutes: 15))
    }

    @Test func cancelledEventCancelsTheRingingCallFromTheApp() throws {
        let cancelledEvent = try #require(buttonEvent(type: 0x04, responseSeconds: 0))

        let activityChange = ActivityChange(buttonEvent: cancelledEvent, callPhase: .inCall(activeCall, .ringing), receivedDate: receivedDate)

        #expect(activityChange == .callCancelled(requestDate: activeCall.requestDate, windowMinutes: 15, reason: .fromTheApp))
    }

    @Test(arguments: [UInt8(0x03), 0x04])
    func callEventWithoutARingingCallChangesNothing(eventType: UInt8) throws {
        let callEvent = try #require(buttonEvent(type: eventType, responseSeconds: 0))

        for callPhase in [CallPhase.idle, .waitingForButton, .inCall(activeCall, .alerting)] {
            #expect(ActivityChange(buttonEvent: callEvent, callPhase: callPhase, receivedDate: receivedDate) == nil)
        }
    }

    @Test func connectionLossWhileRingingCancelsTheCall() {
        let activityChange = ActivityChange(callStatus: nil, callPhase: .inCall(activeCall, .ringing), receivedDate: receivedDate)

        #expect(activityChange == .callCancelled(requestDate: activeCall.requestDate, windowMinutes: 15, reason: .connectionLost))
    }

    @Test func connectionLossDuringTheAlertStopsIt() {
        let activityChange = ActivityChange(callStatus: nil, callPhase: .inCall(activeCall, .alerting), receivedDate: receivedDate)

        #expect(activityChange == .alertStopped(stopDate: receivedDate, reason: .connectionLost))
    }

    @Test func idleStatusDuringTheAlertStopsItFromTheApp() throws {
        let idleStatus = try #require(callStatus(state: 0))

        let activityChange = ActivityChange(callStatus: idleStatus, callPhase: .inCall(activeCall, .alerting), receivedDate: receivedDate)

        #expect(activityChange == .alertStopped(stopDate: receivedDate, reason: .fromTheApp))
    }

    @Test func otherStatusChangesChangeNothing() throws {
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
            #expect(ActivityChange(callStatus: callStatus, callPhase: callPhase, receivedDate: receivedDate) == nil)
        }
    }

    private func buttonEvent(type: UInt8, responseSeconds: UInt16) -> ButtonEvent? {
        ButtonEvent(data: Data([type, 0x01, UInt8(responseSeconds & 0xFF), UInt8(responseSeconds >> 8)]))
    }

    private func callStatus(state: UInt8) -> CallStatus? {
        CallStatus(data: Data([state, 0x00, 0x00]))
    }
}
