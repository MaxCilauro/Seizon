//
//  CallServiceTests.swift
//  seizonTests
//

import Testing

@testable import seizon

@MainActor
struct CallServiceTests {

    @Test(arguments: [-1, 0, 241, 256, 300])
    func requestOutsideTheAllowedWindowDoesNotCrash(windowMinutes: Int) {
        let callService = CallService(
            buttonConnection: ButtonConnection(),
            activityStore: ActivityStore(modelContainer: .inMemoryActivity),
            toastService: ToastService()
        )

        callService.requestPress(windowMinutes: windowMinutes)
    }
}
