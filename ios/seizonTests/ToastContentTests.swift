//
//  ToastContentTests.swift
//  seizonTests
//

import Testing
import Foundation

@testable import seizon

@MainActor
struct ToastContentTests {

    private let requestDate = Date(timeIntervalSinceReferenceDate: 100)
    private let pressDate = Date(timeIntervalSinceReferenceDate: 230)

    @Test func answeredCallShowsTheResponseTime() {
        let activityChange = ActivityChange.callAnswered(requestDate: requestDate, windowMinutes: 15, pressDate: pressDate)

        #expect(ToastContent(activityChange: activityChange) == .answered(responseSeconds: 130))
    }

    @Test func pressDuringTheAlertShowsTheTimeSinceTheRequest() {
        let activityChange = ActivityChange.alertAnswered(requestDate: requestDate, pressDate: pressDate)

        #expect(ToastContent(activityChange: activityChange) == .answeredLate(secondsSinceRequest: 130))
    }

    @Test func pressOutsideACallShowsAButtonPress() {
        #expect(ToastContent(activityChange: .buttonPressed(pressDate: pressDate)) == .buttonPressed(pressDate: pressDate))
    }

    @Test func callAndAlertEndingsShowNoToast() {
        let activityChanges: [ActivityChange] = [
            .callExpired(requestDate: requestDate, windowMinutes: 15),
            .callCancelled(requestDate: requestDate, windowMinutes: 15, reason: .fromTheApp),
            .callCancelled(requestDate: requestDate, windowMinutes: 15, reason: .connectionLost),
            .alertStopped(stopDate: pressDate, reason: .fromTheApp),
            .alertStopped(stopDate: pressDate, reason: .connectionLost),
        ]

        for activityChange in activityChanges {
            #expect(ToastContent(activityChange: activityChange) == nil)
        }
    }
}
