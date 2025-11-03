//
//  TimerManager.swift
//  PomPom
//
//  Created by Raul Sosa on 03/11/25.
//

import Foundation
import Combine
import UserNotifications
import SwiftUI

@MainActor
final class TimerManager: ObservableObject {

    @Published var phase: TimerPhase = .focus
    @Published var isRunning: Bool = false
    @Published var timeRemaining: Int = 25 * 60
    @Published var totalDuration: Int = 25 * 60
    @Published var activeTask: TaskEntity?
    @Published var completedFocusInCycle: Int = 0
    @Published var isStrictMode: Bool = false

    // Callback para avisar cuando se completa una sesión de Focus
    var onSessionCompleted: (() -> Void)?

    var defaultFocusMinutes = 25
    var defaultShortBreakMinutes = 5
    var defaultLongBreakMinutes = 15
    var defaultSessionsBeforeLongBreak = 4

    private var ticker: AnyCancellable?
    private var backgroundObserver: AnyCancellable?
    private var foregroundObserver: AnyCancellable?
    private var lastBackgroundDate: Date?

    init() {
        observeAppLifecycle()
    }

    func bindToTask(_ task: TaskEntity?) {
        activeTask = task
        resetToPhase(.focus)
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        startTicker()
    }

    func pause() {
        isRunning = false
        stopTicker()
    }

    func reset() {
        isRunning = false
        stopTicker()
        resetToPhase(phase)
    }

    func skip() {
        isRunning = false
        stopTicker()
        onPhaseCompleted()
    }

    func pickPhase(_ newPhase: TimerPhase) {
        isRunning = false
        stopTicker()
        resetToPhase(newPhase)
    }

    private func startTicker() {
        stopTicker()
        ticker = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self else { return }
                guard self.isRunning else { return }
                if self.timeRemaining > 0 {
                    self.timeRemaining -= 1
                } else {
                    self.isRunning = false
                    self.stopTicker()
                    self.notifyPhaseCompleted()
                    self.onPhaseCompleted()
                }
            }
    }

    private func stopTicker() {
        ticker?.cancel()
        ticker = nil
    }

    private func resetToPhase(_ p: TimerPhase) {
        phase = p
        let duration = durationForPhase(p)
        totalDuration = duration
        timeRemaining = duration
    }

    private func durationForPhase(_ p: TimerPhase) -> Int {
        let fm = activeTask?.focusMinutes ?? defaultFocusMinutes
        let sb = activeTask?.shortBreakMinutes ?? defaultShortBreakMinutes
        let lb = activeTask?.longBreakMinutes ?? defaultLongBreakMinutes
        switch p {
        case .focus: return fm * 60
        case .shortBreak: return sb * 60
        case .longBreak: return lb * 60
        }
    }

    private func onPhaseCompleted() {
        switch phase {
        case .focus:
            if let task = activeTask {
                task.completedSessions += 1
            }
            // Avisar para que la UI persista cambios (SwiftData save)
            onSessionCompleted?()

            completedFocusInCycle += 1
            let target = activeTask?.sessionsBeforeLongBreak ?? defaultSessionsBeforeLongBreak
            if completedFocusInCycle >= target {
                completedFocusInCycle = 0
                resetToPhase(.longBreak)
            } else {
                resetToPhase(.shortBreak)
            }
        case .shortBreak, .longBreak:
            resetToPhase(.focus)
        }
    }

    private func notifyPhaseCompleted() {
        let content = UNMutableNotificationContent()
        switch phase {
        case .focus:
            content.title = "Focus done!"
            content.subtitle = "Take a break."
        case .shortBreak:
            content.title = "Short break done!"
            content.subtitle = "Back to focus."
        case .longBreak:
            content.title = "Long break done!"
            content.subtitle = "Back to focus."
        }
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req)
    }

    private func observeAppLifecycle() {
        backgroundObserver = NotificationCenter.default.publisher(for: UIScene.willDeactivateNotification)
            .sink { [weak self] _ in
                guard let self else { return }
                self.lastBackgroundDate = Date()
                if self.isStrictMode {
                    self.isRunning = false
                    self.stopTicker()
                    self.resetToPhase(self.phase)
                }
            }

        foregroundObserver = NotificationCenter.default.publisher(for: UIScene.didActivateNotification)
            .sink { [weak self] _ in
                guard let self else { return }
                if !self.isStrictMode, let last = self.lastBackgroundDate, self.isRunning {
                    let delta = Int(Date().timeIntervalSince(last))
                    self.timeRemaining = max(0, self.timeRemaining - delta)
                }
                self.lastBackgroundDate = nil
            }
    }
}
