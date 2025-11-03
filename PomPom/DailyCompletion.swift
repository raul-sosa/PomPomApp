//
//  DailyCompletion.swift
//  PomPom
//
//  Created by Raul Sosa on 03/11/25.
//

import Foundation
import SwiftData

@Model
final class DailyCompletion {
    @Attribute(.unique) var id: UUID
    var date: Date // normalizada a medianoche

    init(id: UUID = UUID(), date: Date) {
        self.id = id
        self.date = DailyCompletion.normalizeToMidnight(date)
    }

    static func normalizeToMidnight(_ date: Date, calendar: Calendar = .current) -> Date {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return calendar.date(from: comps) ?? date
    }
}
