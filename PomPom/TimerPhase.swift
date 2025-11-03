//
//  TimerPhase.swift
//  PomPom
//
//  Created by Raul Sosa on 03/11/25.
//

import Foundation

enum TimerPhase: String, CaseIterable, Identifiable {
    case focus
    case shortBreak
    case longBreak

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .focus: return "Focus"
        case .shortBreak: return "Short Break"
        case .longBreak: return "Long Break"
        }
    }
}
