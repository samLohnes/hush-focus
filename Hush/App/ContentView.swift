import SwiftUI

/// Root view with a 3-tab layout: Timer, Stats, Profiles.
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var coordinator: SessionCoordinator?

    var body: some View {
        TabView {
            Group {
                if let coordinator {
                    TimerView(coordinator: coordinator)
                } else {
                    ProgressView()
                }
            }
            .tabItem {
                Label("Timer", systemImage: "clock.fill")
            }

            StatsPlaceholderView()
                .tabItem {
                    Label("Stats", systemImage: "chart.bar.fill")
                }
            ProfilesPlaceholderView()
                .tabItem {
                    Label("Profiles", systemImage: "list.bullet")
                }
        }
        .onAppear {
            if coordinator == nil {
                setupCoordinator()
            }
        }
    }

    private func setupCoordinator() {
        let engine = TimerEngine()
        let blocking = BlockingManager()
        let focus = FocusManager()
        let dm = DataManager(modelContainer: modelContext.container)
        coordinator = SessionCoordinator(
            engine: engine,
            blockingManager: blocking,
            focusManager: focus,
            dataManager: dm
        )
    }
}

// MARK: - Placeholder Views

/// Placeholder for the Stats tab until StatsView is implemented.
struct StatsPlaceholderView: View {
    var body: some View {
        NavigationStack {
            Text("Stats")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
                .navigationTitle("Stats")
        }
    }
}

/// Placeholder for the Profiles tab until ProfileListView is implemented.
struct ProfilesPlaceholderView: View {
    var body: some View {
        NavigationStack {
            Text("Profiles")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
                .navigationTitle("Profiles")
        }
    }
}
