import Foundation

/// Constants for shared state between the main app and extensions via App Group UserDefaults.
enum SharedKeys {
    static let suiteName = "group.com.hush-focus.shared"
    static let isSessionActive = "isSessionActive"
    static let currentIntervalEndTime = "currentIntervalEndTime"
    static let overrideRequested = "overrideRequested"
    static let overrideRequestedAt = "overrideRequestedAt"
    static let activeProfileBlockedApps = "activeProfileBlockedApps"

    /// Shared UserDefaults. Uses the App Group suite when available,
    /// falls back to standard UserDefaults (simulator / missing entitlement).
    static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }
}
