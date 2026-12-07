//
//  Date+RelativeDay.swift
//  seizon
//

import Foundation

extension Date {

    var relativeDay: String {
        Date.relativeDayFormatter.string(from: self)
    }

    var relativeDayAndTime: String {
        Date.relativeDayAndTimeFormatter.string(from: self)
    }

    private static let relativeDayFormatter = relativeFormatter(timeStyle: .none)
    private static let relativeDayAndTimeFormatter = relativeFormatter(timeStyle: .short)

    private static func relativeFormatter(timeStyle: DateFormatter.Style) -> DateFormatter {
        let dateFormatter = DateFormatter()

        dateFormatter.locale = .autoupdatingCurrent
        dateFormatter.timeZone = .autoupdatingCurrent
        dateFormatter.calendar = .autoupdatingCurrent
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = timeStyle
        dateFormatter.doesRelativeDateFormatting = true

        return dateFormatter
    }
}
