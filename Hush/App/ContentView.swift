import SwiftUI

/// Root view with a 3-tab layout: Timer, Stats, Profiles.
struct ContentView: View {
    var body: some View {
        TabView {
            TimerPlaceholderView()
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
    }
}

// MARK: - Placeholder Views

/// Placeholder for the Timer tab until TimerView is implemented.
struct TimerPlaceholderView: View {
    var body: some View {
        NavigationStack {
            Text("Timer")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
                .navigationTitle("Timer")
        }
    }
}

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

#Preview {
    ContentView()
}
