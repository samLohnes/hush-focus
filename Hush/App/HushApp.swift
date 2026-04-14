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
