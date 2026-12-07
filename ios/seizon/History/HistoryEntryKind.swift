//
//  HistoryEntryKind.swift
//  seizon
//

enum HistoryEntryKind: String, Codable {

    case answered
    case answeredLate
    case expired
    case alertStopped
    case cancelled
    case buttonPressed
}
