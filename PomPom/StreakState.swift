//
//  StreakState.swift
//  PomPom
//
//  Created by Raul Sosa on 03/11/25.
//

import Foundation
import SwiftData

@Model
final class StreakState {
    @Attribute(.unique) var id: UUID
    var currentStreak: Int
    var bestStreak: Int
    var lastCheckInDate: Date? // fecha del último check-in (normalizada a medianoche)
    var availableProtectors: Int

    init(
        id: UUID = UUID(),
        currentStreak: Int = 0,
        bestStreak: Int = 0,
        lastCheckInDate: Date? = nil,
        availableProtectors: Int = 0
    ) {
        self.id = id
        self.currentStreak = currentStreak
        self.bestStreak = bestStreak
        self.lastCheckInDate = lastCheckInDate
        self.availableProtectors = availableProtectors
    }
}
