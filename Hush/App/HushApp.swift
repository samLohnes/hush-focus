import SwiftUI
import SwiftData

/// Main entry point for the Hush app.
@main
struct HushApp: App {
    /// Shared SwiftData model container using the App Group container for extension access.
    let modelContainer: ModelContainer

    init() {
        do {
            let schema = Schema([
                TimerProfile.self,
                FocusSession.self,
                OverrideEvent.self,
                UserSettings.self,
            ])
            let config = ModelConfiguration(
                "Hush",
                schema: schema,
                url: HushApp.sharedStoreURL,
                cloudKitDatabase: .none
            )
            modelContainer = try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Failed to create SwiftData ModelContainer: \(error)")
        }

        configureTabBarAppearance()
    }

    /// Configures the tab bar before any views are created.
    private static func configureAppearance() {
        let appearance = UITabBarAppearance()
        appearance.configureWithDefaultBackground()
        appearance.backgroundColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1)
                : UIColor(red: 0.98, green: 0.97, blue: 0.96, alpha: 1)
        }

        let sageColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.55, green: 0.78, blue: 0.60, alpha: 1)
                : UIColor(red: 0.45, green: 0.68, blue: 0.53, alpha: 1)
        }
        let secondaryColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.63, green: 0.63, blue: 0.63, alpha: 1)
                : UIColor(red: 0.42, green: 0.42, blue: 0.42, alpha: 1)
        }

        appearance.stackedLayoutAppearance.normal.iconColor = secondaryColor
        appearance.stackedLayoutAppearance.normal.titleTextAttributes = [
            .foregroundColor: secondaryColor
        ]
        appearance.stackedLayoutAppearance.selected.iconColor = sageColor
        appearance.stackedLayoutAppearance.selected.titleTextAttributes = [
            .foregroundColor: sageColor
        ]

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    private func configureTabBarAppearance() {
        Self.configureAppearance()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(modelContainer)
    }

    /// URL for the shared SwiftData store. Uses the App Group container when available
    /// (device with entitlements), falls back to the default app support directory (simulator).
    static var sharedStoreURL: URL {
        if let containerURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: "group.com.hush-focus.shared"
        ) {
            return containerURL.appendingPathComponent("Hush.store")
        }
        // Fallback for simulator / missing entitlement
        return URL.applicationSupportDirectory.appendingPathComponent("Hush.store")
    }
}
