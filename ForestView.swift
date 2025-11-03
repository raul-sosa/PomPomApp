//
//  ForestView.swift
//  PomPom
//
//  Created by Raul Sosa on 03/11/25.
//

import SwiftUI
import SwiftData
import UserNotifications

struct ForestView: View {

    @Environment(\.modelContext) private var context
    @Query(sort: \TaskEntity.createdAt, order: .reverse) private var tasks: [TaskEntity]
    @Query private var streakStates: [StreakState]
    @Query private var checkIns: [DailyCheckIn]
    @Query private var completions: [DailyCompletion]

    @State private var showPaywall: Bool = false
    @State private var notificationsEnabled: Bool = false

    private var streak: StreakState {
        if let s = streakStates.first { return s }
        let s = StreakState()
        context.insert(s)
        try? context.save()
        return s
    }

    // Sesiones totales y nivel
    private var totalSessions: Int { tasks.reduce(0) { $0 + $1.completedSessions } }
    private var level: Int { totalSessions } // 1 sesión = 1 nivel

    // Barra "g"
    private let maxProgress: Double = 600
    private var currentProgress: Double { Double(totalSessions) * 40.0 }

    // Calendario
    @State private var currentMonth: Date = Date()
    private var calendar: Calendar { var c = Calendar.current; c.firstWeekday = 2; return c } // Monday first

    // Check-in helpers
    private var today: Date { DailyCheckIn.normalizeToMidnight(Date(), calendar: calendar) }
    private var yesterday: Date {
        DailyCheckIn.normalizeToMidnight(calendar.date(byAdding: .day, value: -1, to: today) ?? today, calendar: calendar)
    }
    private var hasCheckedToday: Bool {
        checkIns.contains(where: { DailyCheckIn.normalizeToMidnight($0.date, calendar: calendar) == today })
    }
    private var hasCheckedYesterday: Bool {
        checkIns.contains(where: { DailyCheckIn.normalizeToMidnight($0.date, calendar: calendar) == yesterday })
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header compacto siempre visible
                headerProgress
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .padding(.bottom, 12)
                    .background(Color.black)

                ScrollView {
                    VStack(spacing: 0) {
                        gardenSection
                            .frame(height: 260)

                        activitiesSection
                            .padding(20)
                            .background(Color.black)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .offset(y: -10)
                    }
                }
                .background(Color.black)
            }
            .navigationTitle("Forest")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.black, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .background(Color.black.ignoresSafeArea())
            .onAppear {
                refreshNotificationAuthorizationStatus()
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
                    .preferredColorScheme(.dark)
            }
        }
    }

    // Header compacto con LV y barra
    private var headerProgress: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text("LV \(level)")
                    .font(.headline)
                    .foregroundStyle(.white)
                ProgressView(value: min(currentProgress, maxProgress), total: maxProgress)
                    .tint(.green)
                Text(String(format: "%.0fg / %.0fg", min(currentProgress, maxProgress), maxProgress))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.75))
            }
            Spacer()
            Image(systemName: "leaf.fill")
                .font(.largeTitle)
                .foregroundStyle(.green)
                .padding(8)
                .background(Color.white.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    // Jardín visual
    private var gardenSection: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.10, blue: 0.14),
                    Color(red: 0.07, green: 0.07, blue: 0.07)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Image(systemName: "tree.fill")
                .resizable()
                .scaledToFit()
                .frame(height: 150)
                .foregroundStyle(.green)
                .padding(.top, 40)
        }
    }

    // Activities
    private var activitiesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Activities")
                .font(.title2)
                .bold()
                .foregroundStyle(.white)
                .padding(.bottom, 4)

            // Recordatorios diarios (notificaciones locales)
            activityCard {
                HStack(spacing: 12) {
                    Image(systemName: "bell.badge")
                        .font(.title3)
                        .foregroundStyle(.yellow)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Daily reminders")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text(notificationsEnabled ? "Reminders are ON" : "Get a daily reminder to use the app")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                    Button {
                        toggleDailyReminders()
                    } label: {
                        Text(notificationsEnabled ? "Turn off" : "Enable")
                            .font(.subheadline).bold()
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.white.opacity(0.12))
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            // Daily login
            activityCard {
                HStack(spacing: 12) {
                    Image(systemName: hasCheckedToday ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(hasCheckedToday ? .green : .gray)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Daily login")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text(hasCheckedToday ? "Already checked in today" : "Tap to check in today")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                    Button {
                        handleDailyCheckIn()
                    } label: {
                        Text(hasCheckedToday ? "Done" : "Check in")
                            .font(.subheadline).bold()
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(hasCheckedToday ? Color.green.opacity(0.2) : Color.white.opacity(0.12))
                            .foregroundStyle(hasCheckedToday ? .green : .white)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(hasCheckedToday)
                }
            }

            // Streak info
            activityCard {
                HStack(spacing: 12) {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(.orange)
                        .font(.title3)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Streak")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text("Current: \(streak.currentStreak) • Best: \(streak.bestStreak)")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                    HStack(spacing: 8) {
                        Image(systemName: "shield.lefthalf.filled")
                            .foregroundStyle(.green)
                        Text("\(streak.availableProtectors)")
                            .font(.subheadline).bold()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.08))
                    .clipShape(Capsule())
                }
            }

            // Calendario mensual con marcadores de check-in y completions
            calendarCard

            // Protectores: interfaz de cobro ficticia
            activityCard {
                HStack(spacing: 12) {
                    Image(systemName: "shield")
                        .foregroundStyle(.green)
                        .font(.title3)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Streak protectors")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text("Just for fun: open a fake checkout to get a protector.")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                    Button {
                        showPaywall = true
                    } label: {
                        Text("Get one")
                            .font(.subheadline).bold()
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.white.opacity(0.12))
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            // Resumen de sesiones
            activityCard {
                HStack(spacing: 12) {
                    Image(systemName: "leaf.circle.fill")
                        .foregroundStyle(.green)
                        .font(.title3)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Total sessions")
                            .font(.headline)
                            .foregroundStyle(.white)
                        Text("\(totalSessions) completed")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    Spacer()
                }
            }
        }
    }

    // MARK: - Helpers

    private func activityCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(14)
            .background(Color.white.opacity(0.06))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.08), lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var calendarCard: some View {
        activityCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Calendar")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Spacer()
                    Button {
                        if let prev = calendar.date(byAdding: .month, value: -1, to: currentMonth) {
                            currentMonth = prev
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.white)

                    Button {
                        if let next = calendar.date(byAdding: .month, value: 1, to: currentMonth) {
                            currentMonth = next
                        }
                    } label: {
                        Image(systemName: "chevron.right")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.white)
                }

                let monthDays = makeMonthDays(for: currentMonth)
                let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

                LazyVGrid(columns: columns, spacing: 6) {
                    ForEach(["M","T","W","T","F","S","S"], id: \.self) { d in
                        Text(d)
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.7))
                            .frame(maxWidth: .infinity)
                    }

                    ForEach(monthDays, id: \.self) { day in
                        if day == 0 {
                            Text(" ").frame(height: 28)
                        } else {
                            let date = dateForDay(day, in: currentMonth)
                            let normalized = DailyCheckIn.normalizeToMidnight(date, calendar: calendar)
                            let checked = checkIns.contains { DailyCheckIn.normalizeToMidnight($0.date, calendar: calendar) == normalized }
                            let completed = completions.contains { DailyCompletion.normalizeToMidnight($0.date, calendar: calendar) == normalized }

                            Text("\(day)")
                                .font(.caption)
                                .frame(maxWidth: .infinity, minHeight: 28)
                                .padding(6)
                                .background(checked ? (completed ? Color.green.opacity(0.6) : Color.green.opacity(0.3)) : Color.white.opacity(0.08))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(completed ? Color.yellow.opacity(0.9) : Color.clear, lineWidth: completed ? 2 : 0)
                                )
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                    }
                }
            }
        }
    }

    private func makeMonthDays(for month: Date) -> [Int] {
        let comps = calendar.dateComponents([.year, .month], from: month)
        guard let firstOfMonth = calendar.date(from: comps),
              let range = calendar.range(of: .day, in: .month, for: firstOfMonth)
        else { return [] }

        let firstWeekdayIndex = calendar.component(.weekday, from: firstOfMonth)
        let weekdayMapped = (firstWeekdayIndex + 5) % 7 // Monday=0
        let padding = Array(repeating: 0, count: weekdayMapped)
        return padding + Array(range)
    }

    private func dateForDay(_ day: Int, in month: Date) -> Date {
        var comps = calendar.dateComponents([.year, .month], from: month)
        comps.day = day
        return calendar.date(from: comps) ?? month
    }

    private func handleDailyCheckIn() {
        guard !hasCheckedToday else { return }

        if !hasCheckedYesterday, streak.currentStreak > 0 {
            if streak.availableProtectors > 0 {
                streak.availableProtectors -= 1
            } else {
                streak.currentStreak = 0
            }
        }

        let entry = DailyCheckIn(date: today)
        context.insert(entry)

        streak.currentStreak += 1
        streak.bestStreak = max(streak.bestStreak, streak.currentStreak)
        streak.lastCheckInDate = today

        try? context.save()
    }

    // MARK: - Notificaciones diarias

    private func refreshNotificationAuthorizationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                notificationsEnabled = (settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional)
            }
        }
    }

    private func toggleDailyReminders() {
        if notificationsEnabled {
            // “Apagar”: no hay API para desprogramar todo fácilmente sin llevar IDs; como ejemplo, borramos pendientes
            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            notificationsEnabled = false
        } else {
            requestNotificationPermission { granted in
                if granted {
                    scheduleDailyReminder()
                    notificationsEnabled = true
                }
            }
        }
    }

    private func requestNotificationPermission(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            DispatchQueue.main.async { completion(granted) }
        }
    }

    private func scheduleDailyReminder(at hour: Int = 9, minute: Int = 0) {
        let content = UNMutableNotificationContent()
        content.title = "Time to grow your forest"
        content.subtitle = "Open PomPom and complete a session today."
        content.sound = .default

        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: "daily.reminder.pompom", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: TaskEntity.self, StreakState.self, DailyCheckIn.self, DailyCompletion.self, configurations: config)
    let context = container.mainContext

    // Datos de ejemplo
    let t1 = TaskEntity(title: "Study", completedSessions: 5)
    let t2 = TaskEntity(title: "Design", completedSessions: 8)
    context.insert(t1); context.insert(t2)
    let s = StreakState(currentStreak: 3, bestStreak: 7, lastCheckInDate: Date(), availableProtectors: 1)
    context.insert(s)
    context.insert(DailyCheckIn(date: Date()))
    context.insert(DailyCompletion(date: Date()))

    return ForestView()
        .environment(\.modelContext, context)
        .preferredColorScheme(.dark)
}
