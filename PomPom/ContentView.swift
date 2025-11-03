import SwiftUI
import SwiftData

struct ContentView: View {
    @StateObject private var appState = AppState()

    init() {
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
        ZStack {
            TabView {
                TimerView()
                    .tabItem {
                        Image(systemName: "timer")
                        Text("Timer")
                    }

                ForestView()
                    .tabItem {
                        Image(systemName: "leaf.fill")
                        Text("Forest")
                    }

                StatsView()
                    .tabItem {
                        Image(systemName: "chart.bar.xaxis")
                        Text("Stats")
                    }
            }
            .environmentObject(appState)
            .preferredColorScheme(.dark)
            .background(Color.black)

            if appState.hideTabs {
                // Overlay que bloquea interacción con la TabBar (y toda la UI si quieres)
                Color.black.opacity(0.001).ignoresSafeArea() // bloquea taps
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Item.self, inMemory: true)
}
