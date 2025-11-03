//
//  PomPomApp.swift
//  PomPom
//
//  Created by Raul Sosa on 03/11/25.
//

import SwiftUI
import SwiftData

@main
struct PomPomApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(for: [TaskEntity.self, Item.self, StreakState.self, DailyCheckIn.self, DailyCompletion.self])
    }
}
