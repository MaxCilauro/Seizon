//
//  Duration.UnitsFormatStyle+ResponseTime.swift
//  seizon
//

import Foundation

extension FormatStyle where Self == Duration.UnitsFormatStyle {

    static var responseTime: Duration.UnitsFormatStyle {
        .units(allowed: [.hours, .minutes, .seconds], width: .abbreviated)
    }

    static var lateResponseTime: Duration.UnitsFormatStyle {
        .units(allowed: [.hours, .minutes], width: .abbreviated)
    }
}
