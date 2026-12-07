//
//  ButtonCommand.swift
//  seizon
//

import Foundation

enum ButtonCommand {

    case request(windowMinutes: UInt8)
    case cancelOrStopAlert

    var data: Data {
        switch self {
        case .request(let windowMinutes):
            Data([0x01, windowMinutes])

        case .cancelOrStopAlert:
            Data([0x02])
        }
    }
}
