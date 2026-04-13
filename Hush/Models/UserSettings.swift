import Foundation
import SwiftData

/// Singleton settings record for the app.
@Model
final class UserSettings {
    /// Unique identifier (only one record should exist).
    @Attribute(.unique) var id: UUID
    /// Whether Screen Time permission has been granted.
    var screenTimePermissionGranted: Bool
    /// Whether the user has completed guided Focus setup in Settings.
    var focusModeSetUp: Bool
    /// Currently selected profile ID.
    var activeProfileId: UUID?
    /// How long the override delay lasts in seconds (5–60).
    var overrideDelaySeconds: Int
    /// Whether the tutorial + permissions flow has been completed.
    var hasCompletedOnboarding: Bool
    /// Whether the Profiles tab tooltip has been shown and dismissed.
    var hasShownOnboardingTooltip: Bool
    /// Whether notification permission has been requested.
    var hasRequestedNotificationPermission: Bool

    init(
        id: UUID = UUID(),
        screenTimePermissionGranted: Bool = false,
        focusModeSetUp: Bool = false,
        activeProfileId: UUID? = nil,
        overrideDelaySeconds: Int = 15,
        hasCompletedOnboarding: Bool = false,
        hasShownOnboardingTooltip: Bool = false,
        hasRequestedNotificationPermission: Bool = false
    ) {
        self.id = id
        self.screenTimePermissionGranted = screenTimePermissionGranted
        self.focusModeSetUp = focusModeSetUp
        self.activeProfileId = activeProfileId
        self.overrideDelaySeconds = overrideDelaySeconds
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.hasShownOnboardingTooltip = hasShownOnboardingTooltip
        self.hasRequestedNotificationPermission = hasRequestedNotificationPermission
    }

    /// Returns the existing singleton settings record, or creates one with defaults.
    static func fetchOrCreate(context: ModelContext) throws -> UserSettings {
        let descriptor = FetchDescriptor<UserSettings>()
        let existing = try context.fetch(descriptor)
        if let settings = existing.first {
            return settings
        }
        let settings = UserSettings()
        context.insert(settings)
        try context.save()
        return settings
    }
}
