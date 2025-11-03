//
//  ContentView.swift
//  PomPom
//
//  Created by Raul Sosa on 03/11/25.
//
import SwiftUI
import SwiftData

struct ContentView: View {
    init() {
        // Personalizar UITabBar para modo oscuro
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor.black
        appearance.stackedLayoutAppearance.selected.iconColor = .white
        appearance.stackedLayoutAppearance.selected.titleTextAttributes = [.foregroundColor: UIColor.white]
        appearance.stackedLayoutAppearance.normal.iconColor = UIColor.systemGray
        appearance.stackedLayoutAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor.systemGray]

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
        UITabBar.appearance().unselectedItemTintColor = .systemGray
        UITabBar.appearance().tintColor = .white
        UITabBar.appearance().barTintColor = .black
        UITabBar.appearance().isTranslucent = false
    }

    var body: some View {
        TabView {
            // Pestaña 1: Temporizador (la vista principal)
            TimerView()
                .tabItem {
                    Image(systemName: "timer")
                    Text("Timer")
                }

            // Pestaña 2: Bosque (Tu jardín digital)
            ForestView()
                .tabItem {
                    Image(systemName: "leaf.fill")
                    Text("Forest")
                }

            // Pestaña 3: Estadísticas y Tareas
            StatsView()
                .tabItem {
                    Image(systemName: "chart.bar.xaxis")
                    Text("Stats")
                }
        }
        .preferredColorScheme(.dark) // redundante con el App, pero asegura el esquema aquí también
        .background(Color.black)     // fondo oscuro detrás del TabView
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Item.self, inMemory: true)
}

