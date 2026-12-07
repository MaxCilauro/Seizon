//
//  ResponseWindow.swift
//  seizon
//

enum ResponseWindow {

    static let defaultMinutes = 15
    static let allowedMinutes = 1...240

    static func minutes(fromText text: String) -> Int? {
        guard let minutes = Int(text), allowedMinutes.contains(minutes) else {
            return nil
        }

        return minutes
    }
}
