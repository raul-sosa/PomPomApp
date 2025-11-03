//
//  StatsView.swift
//  PomPom
//
//  Created by Raul Sosa on 03/11/25.
//

import SwiftUI
import SwiftData

struct StatsView: View {

    @Query(sort: \TaskEntity.createdAt, order: .reverse) private var tasks: [TaskEntity]

    init() {
        UITableView.appearance().backgroundColor = UIColor.black
        UITableViewCell.appearance().backgroundColor = UIColor.clear
    }

    var body: some View {
        NavigationStack {
            List {
                Section(header: Text("Overview").foregroundStyle(.white.opacity(0.9))) {
                    // Datos estáticos de ejemplo; aquí puedes computar a partir de tasks si quieres
                    StatRow(title: "Today", time: "—", pomodoros: tasks.reduce(0) { $0 + $1.completedSessions })
                    StatRow(title: "This Week", time: "—", pomodoros: tasks.reduce(0) { $0 + $1.completedSessions })
                }
                .listRowBackground(Color.white.opacity(0.04))

                Section(header: Text("Tasks").foregroundStyle(.white.opacity(0.9))) {
                    ForEach(tasks) { task in
                        HStack(spacing: 15) {
                            Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                                .font(.title2)
                                .foregroundStyle(task.isCompleted ? .green : .gray)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(task.title)
                                    .foregroundStyle(task.isCompleted ? .gray : .white)
                                    .strikethrough(task.isCompleted, color: .gray)
                                Text("Sessions: \(task.completedSessions)")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.6))
                            }
                        }
                        .padding(.vertical, 6)
                    }
                }
                .listRowBackground(Color.white.opacity(0.04))
            }
            .scrollContentBackground(.hidden)
            .background(Color.black)
            .navigationTitle("Statistics")
            .toolbarBackground(Color.black, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
    }
}

// SUB-VISTA: Fila de Estadística
struct StatRow: View {
    let title: String
    let time: String
    let pomodoros: Int

    var body: some View {
        HStack {
            Text(title).foregroundStyle(.white)
            Spacer()
            Text(time).foregroundStyle(.white.opacity(0.7))
            Text("\(pomodoros)")
                .font(.caption).bold()
                .padding(6)
                .background(Color.white.opacity(0.15))
                .foregroundStyle(.white)
                .clipShape(Circle())
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: TaskEntity.self, configurations: config)
    let context = container.mainContext
    let sample = TaskEntity(title: "Sample Task", completedSessions: 3)
    context.insert(sample)

    return StatsView()
        .environment(\.modelContext, context)
        .preferredColorScheme(.dark)
}
