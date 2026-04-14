import SwiftUI
import SwiftData

/// Root view — shows onboarding on first launch, then the 3-tab layout.
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var coordinator: SessionCoordinator?
    @State private var hasCompletedOnboarding: Bool?
    @AppStorage("appearanceMode") private var appearanceMode: Int = 0

    private var colorScheme: ColorScheme? {
        switch appearanceMode {
        case 1: .light
        case 2: .dark
        default: nil
        }
    }

    var body: some View {
        Group {
            if let hasCompletedOnboarding, !hasCompletedOnboarding, let coordinator {
                OnboardingView(
                    blockingManager: coordinator.blockingManager,
                    focusManager: coordinator.focusManager,
                    dataManager: coordinator.dataManager
                ) {
                    completeOnboarding()
                }
            } else if coordinator != nil {
                mainTabView
            } else {
                ProgressView()
            }
        }
        .onAppear {
            if coordinator == nil {
                setupCoordinator()
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                coordinator?.handleForegroundTransition()
            }
        }
        .preferredColorScheme(colorScheme)
    }

    private var mainTabView: some View {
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

            Group {
                if let coordinator {
                    StatsView(dataManager: coordinator.dataManager)
                } else {
                    ProgressView()
                }
            }
            .tabItem {
                Label("Stats", systemImage: "chart.bar.fill")
            }

            Group {
                if let coordinator {
                    ProfileListView(
                        dataManager: coordinator.dataManager,
                        blockingManager: coordinator.blockingManager,
                        focusManager: coordinator.focusManager,
                        isSessionActive: coordinator.isSessionActive
                    )
                } else {
                    ProgressView()
                }
            }
            .tabItem {
                Label("Profiles", systemImage: "list.bullet")
            }
        }
        .tint(HushColors.sage)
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

        // Check onboarding state
        let settings = try? UserSettings.fetchOrCreate(context: modelContext)
        hasCompletedOnboarding = settings?.hasCompletedOnboarding ?? false

        // Reconcile any session that was active when the app was killed
        Task { await coordinator?.reconcileOnLaunch() }
    }

    private func completeOnboarding() {
        if let settings = try? UserSettings.fetchOrCreate(context: modelContext) {
            settings.hasCompletedOnboarding = true
            try? modelContext.save()
        }
        withAnimation {
            hasCompletedOnboarding = true
        }
    }
}
