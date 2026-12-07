//
//  ButtonPress.swift
//  seizon
//

import SwiftData
import Foundation

@Model
final class ButtonPress {

    #Index<ButtonPress>([\.date])

    var date: Date
    var answeredCall: Call?

    init(date: Date) {
        self.date = date
    }
}

extension FetchDescriptor where T == ButtonPress {

    static var newestButtonPress: FetchDescriptor<ButtonPress> {
        var fetchDescriptor = FetchDescriptor<ButtonPress>(sortBy: [SortDescriptor(\.date, order: .reverse)])

        fetchDescriptor.fetchLimit = 1

        return fetchDescriptor
    }
}
