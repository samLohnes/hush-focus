import ManagedSettingsUI
import ManagedSettings
import UserNotifications
import Foundation

/// Handles user interactions with the shield overlay.
/// Writes override requests to shared UserDefaults for the main app to detect on foreground.
class HushShieldActionDelegate: ShieldActionDelegate {
    private let defaults = SharedKeys.sharedDefaults

    override func handle(
        action: ShieldAction,
        for application: ApplicationToken,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        handleAction(action, completionHandler: completionHandler)
    }

    override func handle(
        action: ShieldAction,
        for webDomain: WebDomainToken,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        handleAction(action, completionHandler: completionHandler)
    }

    override func handle(
        action: ShieldAction,
        for category: ActivityCategoryToken,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        handleAction(action, completionHandler: completionHandler)
    }

    /// Sends an immediate notification to guide the user back to Hush.
    private func sendOverrideNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Override Requested"
        content.body = "Tap to open Hush and confirm your override."
        content.sound = .default
        content.interruptionLevel = .timeSensitive

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.5, repeats: false)
        let request = UNNotificationRequest(
            identifier: "hush-override-bridge",
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }

    private func handleAction(
        _ action: ShieldAction,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        switch action {
        case .primaryButtonPressed:
            completionHandler(.close)
        case .secondaryButtonPressed:
            defaults.set(true, forKey: SharedKeys.overrideRequested)
            defaults.set(
                Date().timeIntervalSinceReferenceDate,
                forKey: SharedKeys.overrideRequestedAt
            )
            sendOverrideNotification()
            completionHandler(.close)
        @unknown default:
            completionHandler(.close)
        }
    }
}
