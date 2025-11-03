//
//  TimerView.swift
//  PomPom
//
//  Created by Raul Sosa on 03/11/25.
//

import SwiftUI
import UserNotifications
import AVFoundation
import Combine
import SwiftData

struct TimerView: View {

    @Environment(\.modelContext) private var context
    @Query(sort: \TaskEntity.createdAt, order: .reverse) private var tasks: [TaskEntity]

    @StateObject private var manager = TimerManager()

    @State private var audioPlayer: AVAudioPlayer?
    @State private var selectedSound: String = "None"
    @State private var volume: Double = 0.5

    @State private var showWhiteNoiseSheet: Bool = false
    @State private var showFullscreen: Bool = false
    @State private var showingTaskPicker: Bool = false
    @State private var showingTaskEditor: Bool = false
    @State private var taskForEditing: TaskEntity?

    // Strict Mode confirmación
    @State private var showStrictModeAlert: Bool = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 16) {
                // Barra superior
                HStack(spacing: 12) {
                    Menu {
                        Button { showingTaskPicker = true } label: {
                            Label("Select Task…", systemImage: "checklist")
                        }
                        Button { createAndEditNewTask() } label: {
                            Label("New Task", systemImage: "plus")
                        }
                        if let task = manager.activeTask {
                            Button {
                                taskForEditing = task
                                showingTaskEditor = true
                            } label: {
                                Label("Edit Task", systemImage: "pencil")
                            }
                            Button(role: .destructive) { deleteTask(task) } label: {
                                Label("Delete Current Task", systemImage: "trash")
                            }
                        }
                    } label: {
                        HStack {
                            Image(systemName: "checklist")
                            Text(manager.activeTask?.title ?? "Please select a task…")
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(.white.opacity(0.1))
                        .clipShape(Capsule())
                    }

                    Spacer()

                    Menu {
                        ForEach(TimerPhase.allCases) { phase in
                            Button { manager.pickPhase(phase) } label: {
                                Label(phase.displayName, systemImage: icon(for: phase))
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: icon(for: manager.phase))
                            Text(manager.phase.displayName)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(.white.opacity(0.1))
                        .clipShape(Capsule())
                    }
                }
                .padding(.top, 24)
                .padding(.horizontal)

                Spacer()

                // Reloj con anillo de progreso
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.15), lineWidth: 10)
                        .frame(width: 260, height: 260)

                    Circle()
                        .trim(from: 0, to: progressFraction)
                        .stroke(style: StrokeStyle(lineWidth: 10, lineCap: .round, lineJoin: .round))
                        .foregroundStyle(gradientForPhase)
                        .rotationEffect(.degrees(-90))
                        .frame(width: 260, height: 260)
                        .animation(.linear(duration: 0.2), value: progressFraction)

                    Text(formatTime(manager.timeRemaining))
                        .font(.system(size: 64, weight: .thin, design: .rounded))
                }
                .padding(.vertical, 20)

                // Info y acciones de tarea
                if let task = manager.activeTask {
                    VStack(spacing: 8) {
                        if !task.notes.isEmpty {
                            Text(task.notes)
                                .font(.footnote)
                                .foregroundStyle(.white.opacity(0.7))
                                .lineLimit(3)
                                .padding(.horizontal)
                        }
                        HStack(spacing: 12) {
                            Text("Sessions: \(task.completedSessions)")
                                .foregroundStyle(.white.opacity(0.8))
                            Spacer()
                            Button {
                                task.isCompleted.toggle()
                                try? context.save()
                            } label: {
                                Label(task.isCompleted ? "Completed" : "Mark Completed",
                                      systemImage: task.isCompleted ? "checkmark.circle.fill" : "checkmark.circle")
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color.white.opacity(0.12))
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal)
                    }
                }

                Spacer()

                // Botones principales
                HStack(spacing: 14) {
                    Button(action: {
                        manager.isRunning ? manager.pause() : manager.start()
                    }) {
                        Label(manager.isRunning ? "Pause" : "Start", systemImage: manager.isRunning ? "pause.fill" : "play.fill")
                            .font(.headline)
                            .padding(.vertical, 15)
                            .frame(maxWidth: 160)
                            .background(Color.white)
                            .foregroundStyle(Color.black)
                            .clipShape(Capsule())
                            .shadow(radius: 10)
                    }

                    Button(action: manager.skip) {
                        Label("Skip", systemImage: "forward.end.fill")
                            .font(.headline)
                            .padding(.vertical, 15)
                            .frame(maxWidth: 120)
                            .background(Color.white.opacity(0.15))
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }

                    Button(action: manager.reset) {
                        Label("Reset", systemImage: "arrow.counterclockwise")
                            .font(.headline)
                            .padding(.vertical, 15)
                            .frame(maxWidth: 120)
                            .background(Color.white.opacity(0.15))
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                }
                .padding(.bottom, 10)

                // Barra inferior
                HStack(spacing: 30) {
                    ControlBarButton(iconName: "lock.fill", text: "Strict Mode", isSelected: $manager.isStrictMode) {
                        if manager.isStrictMode {
                            manager.isStrictMode = false
                        } else {
                            showStrictModeAlert = true
                        }
                    }

                    ControlBarButton(iconName: "arrow.up.left.and.arrow.down.right", text: "Fullscreen", isSelected: .constant(false)) {
                        showFullscreen.toggle()
                    }

                    ControlBarButton(iconName: "music.note", text: "White Noise", isSelected: .constant(selectedSound != "None")) {
                        showWhiteNoiseSheet.toggle()
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 10)
            }
        }
        .foregroundStyle(.white)
        .onAppear {
            // Guardar automáticamente cuando una sesión de Focus termine
            manager.onSessionCompleted = {
                // Persistir cambios de TaskEntity
                try? context.save()

                // Registrar DailyCompletion para el calendario
                let today = DailyCompletion.normalizeToMidnight(Date())
                let fetch = FetchDescriptor<DailyCompletion>()
                if let existing = try? context.fetch(fetch).first(where: { DailyCompletion.normalizeToMidnight($0.date) == today }) {
                    // Ya existe, no hacemos nada
                    _ = existing // mantener referencia para el compilador
                } else {
                    let entry = DailyCompletion(date: today)
                    context.insert(entry)
                    try? context.save()
                }
            }

            requestNotificationPermission()
            if manager.activeTask == nil, let first = tasks.first {
                manager.bindToTask(first)
            } else if manager.activeTask == nil {
                manager.pickPhase(.focus)
            }
        }
        .alert("Enable Strict Mode?", isPresented: $showStrictModeAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Enable", role: .destructive) {
                manager.isStrictMode = true
                // Notificación informativa (opcional)
                let content = UNMutableNotificationContent()
                content.title = "Strict Mode enabled"
                content.subtitle = "If you leave the app or lock the screen, the session will be invalidated."
                content.sound = .default
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.5, repeats: false)
                let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
                UNUserNotificationCenter.current().add(req)
            }
        } message: {
            Text("If you leave the app or lock the screen during a Focus session, it will be reset and won’t count.")
        }
        .sheet(isPresented: $showWhiteNoiseSheet) {
            WhiteNoiseView(
                selectedSound: $selectedSound,
                volume: $volume,
                audioPlayer: $audioPlayer
            )
            .preferredColorScheme(.dark)
        }
        .fullScreenCover(isPresented: $showFullscreen) {
            FullscreenTimerView2(
                timeRemaining: manager.timeRemaining,
                totalDuration: manager.totalDuration,
                phase: manager.phase
            )
            .overlay(alignment: .topTrailing) {
                // Botón de cerrar visible en fullscreen
                Button {
                    showFullscreen = false
                } label: {
                    Image(systemName: "xmark")
                        .font(.title2)
                        .padding(16)
                        .background(.white.opacity(0.12))
                        .clipShape(Circle())
                        .padding()
                }
            }
            .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $showingTaskPicker) {
            TaskPickerView(
                tasks: tasks,
                onSelect: { task in
                    manager.bindToTask(task)
                },
                onCreate: {
                    createAndEditNewTask()
                },
                onEdit: { task in
                    taskForEditing = task
                    showingTaskEditor = true
                }
            )
            .environment(\.modelContext, context)
            .preferredColorScheme(.dark)
        }
        .sheet(isPresented: $showingTaskEditor) {
            if let task = taskForEditing {
                TaskEditorView(task: task) { savedTask in
                    if manager.activeTask?.id == savedTask.id {
                        manager.bindToTask(savedTask)
                    }
                }
                .environment(\.modelContext, context)
                .preferredColorScheme(.dark)
            }
        }
    }

    private var progressFraction: CGFloat {
        guard manager.totalDuration > 0 else { return 0 }
        let done = CGFloat(manager.totalDuration - manager.timeRemaining)
        return min(max(done / CGFloat(manager.totalDuration), 0), 1)
    }

    private var gradientForPhase: LinearGradient {
        switch manager.phase {
        case .focus:
            return LinearGradient(colors: [.green, .mint], startPoint: .leading, endPoint: .trailing)
        case .shortBreak:
            return LinearGradient(colors: [.blue, .cyan], startPoint: .leading, endPoint: .trailing)
        case .longBreak:
            return LinearGradient(colors: [.purple, .pink], startPoint: .leading, endPoint: .trailing)
        }
    }

    func icon(for phase: TimerPhase) -> String {
        switch phase {
        case .focus: return "timer"
        case .shortBreak: return "cup.and.saucer"
        case .longBreak: return "bed.double"
        }
    }

    func formatTime(_ totalSeconds: Int) -> String {
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
    }

    func createAndEditNewTask() {
        let task = TaskEntity(title: "New Task")
        context.insert(task)
        try? context.save()
        manager.bindToTask(task)
        taskForEditing = task
        showingTaskEditor = true
    }

    func deleteTask(_ task: TaskEntity) {
        if manager.activeTask?.id == task.id {
            manager.bindToTask(nil)
        }
        context.delete(task)
        try? context.save()
    }
}

// Fullscreen con anillo de progreso
struct FullscreenTimerView2: View {
    let timeRemaining: Int
    let totalDuration: Int
    let phase: TimerPhase

    private var progress: CGFloat {
        guard totalDuration > 0 else { return 0 }
        let done = CGFloat(totalDuration - timeRemaining)
        return min(max(done / CGFloat(totalDuration), 0), 1)
    }

    private var gradient: LinearGradient {
        switch phase {
        case .focus:
            return LinearGradient(colors: [.green, .mint], startPoint: .leading, endPoint: .trailing)
        case .shortBreak:
            return LinearGradient(colors: [.blue, .cyan], startPoint: .leading, endPoint: .trailing)
        case .longBreak:
            return LinearGradient(colors: [.purple, .pink], startPoint: .leading, endPoint: .trailing)
        }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.15), lineWidth: 16)
                        .frame(width: 320, height: 320)

                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(style: StrokeStyle(lineWidth: 16, lineCap: .round, lineJoin: .round))
                        .foregroundStyle(gradient)
                        .rotationEffect(.degrees(-90))
                        .frame(width: 320, height: 320)
                        .animation(.linear(duration: 0.2), value: progress)

                    Text(String(format: "%02d:%02d", timeRemaining / 60, timeRemaining % 60))
                        .font(.system(size: 96, weight: .thin, design: .rounded))
                        .foregroundStyle(.white)
                }
            }
        }
    }
}

// Sub-vista: Botón de control inferior
struct ControlBarButton: View {
    let iconName: String
    let text: String
    @Binding var isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: iconName)
                    .font(.callout)
                Text(text)
                    .font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .foregroundStyle(isSelected ? .white : .gray)
        }
    }
}

// Selector de tareas
private struct TaskPickerView: View {
    let tasks: [TaskEntity]
    var onSelect: (TaskEntity) -> Void
    var onCreate: () -> Void
    var onEdit: (TaskEntity) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(tasks) { task in
                        HStack {
                            Button {
                                onSelect(task)
                                dismiss()
                            } label: {
                                HStack {
                                    Text(task.title)
                                        .foregroundStyle(.white)
                                    Spacer()
                                    if task.isCompleted {
                                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                                    }
                                }
                            }
                            .buttonStyle(.plain)

                            Button {
                                onEdit(task)
                            } label: {
                                Image(systemName: "pencil")
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                            .buttonStyle(.plain)
                        }
                        .listRowBackground(Color.white.opacity(0.04))
                    }
                } header: {
                    Text("Tasks").foregroundStyle(.white.opacity(0.9))
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.black)
            .navigationTitle("Select Task")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        onCreate()
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .toolbarBackground(Color.black, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }
}

// Editor de tareas
private struct TaskEditorView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State var title: String
    @State var notes: String
    @State var focusMinutes: Double
    @State var shortBreakMinutes: Double
    @State var longBreakMinutes: Double
    @State var sessionsBeforeLongBreak: Double
    @State var isCompleted: Bool

    let task: TaskEntity
    var onSave: (TaskEntity) -> Void

    init(task: TaskEntity, onSave: @escaping (TaskEntity) -> Void) {
        self.task = task
        self.onSave = onSave
        _title = State(initialValue: task.title)
        _notes = State(initialValue: task.notes)
        _focusMinutes = State(initialValue: Double(task.focusMinutes))
        _shortBreakMinutes = State(initialValue: Double(task.shortBreakMinutes))
        _longBreakMinutes = State(initialValue: Double(task.longBreakMinutes))
        _sessionsBeforeLongBreak = State(initialValue: Double(task.sessionsBeforeLongBreak))
        _isCompleted = State(initialValue: task.isCompleted)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Details").foregroundStyle(.white.opacity(0.9))) {
                    TextField("Title", text: $title)
                        .foregroundStyle(.white)
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                        .foregroundStyle(.white)
                    Toggle("Completed", isOn: $isCompleted)
                        .tint(.green)
                }
                .listRowBackground(Color.white.opacity(0.06))

                Section(header: Text("Pomodoro Settings").foregroundStyle(.white.opacity(0.9))) {
                    Stepper(value: $focusMinutes, in: 5...120, step: 5) {
                        HStack {
                            Text("Focus")
                            Spacer()
                            Text("\(Int(focusMinutes)) min")
                        }
                    }
                    Stepper(value: $shortBreakMinutes, in: 1...30, step: 1) {
                        HStack {
                            Text("Short Break")
                            Spacer()
                            Text("\(Int(shortBreakMinutes)) min")
                        }
                    }
                    Stepper(value: $longBreakMinutes, in: 5...60, step: 5) {
                        HStack {
                            Text("Long Break")
                            Spacer()
                            Text("\(Int(longBreakMinutes)) min")
                        }
                    }
                    Stepper(value: $sessionsBeforeLongBreak, in: 2...8, step: 1) {
                        HStack {
                            Text("Sessions Before Long Break")
                            Spacer()
                            Text("\(Int(sessionsBeforeLongBreak))")
                        }
                    }
                }
                .listRowBackground(Color.white.opacity(0.06))
            }
            .scrollContentBackground(.hidden)
            .background(Color.black)
            .navigationTitle("Edit Task")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(.white)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        task.title = title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Untitled" : title
                        task.notes = notes
                        task.focusMinutes = Int(focusMinutes)
                        task.shortBreakMinutes = Int(shortBreakMinutes)
                        task.longBreakMinutes = Int(longBreakMinutes)
                        task.sessionsBeforeLongBreak = Int(sessionsBeforeLongBreak)
                        task.isCompleted = isCompleted
                        try? context.save()
                        onSave(task)
                        dismiss()
                    }
                    .bold()
                    .foregroundStyle(.white)
                }
            }
            .toolbarBackground(Color.black, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: TaskEntity.self, configurations: config)
    let context = container.mainContext
    let sample = TaskEntity(title: "Sample Task")
    context.insert(sample)

    return TimerView()
        .environment(\.modelContext, context)
        .preferredColorScheme(.dark)
}
