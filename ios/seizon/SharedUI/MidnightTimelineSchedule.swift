//
//  MidnightTimelineSchedule.swift
//  seizon
//

import SwiftUI

struct MidnightTimelineSchedule: TimelineSchedule {

    func entries(from startDate: Date, mode: TimelineScheduleMode) -> some Sequence<Date> {
        sequence(first: startDate) { date in
            Calendar.autoupdatingCurrent.nextDate(
                after: date,
                matching: DateComponents(hour: 0, minute: 0, second: 0),
                matchingPolicy: .nextTime
            )
        }
    }
}

extension TimelineSchedule where Self == MidnightTimelineSchedule {

    static var everyMidnight: MidnightTimelineSchedule {
        MidnightTimelineSchedule()
    }
}
