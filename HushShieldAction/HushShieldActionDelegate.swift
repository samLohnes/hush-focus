import ManagedSettingsUI
import ManagedSettings
import Foundation

/// Handles user interactions with the shield overlay.
/// Writes override requests to shared UserDefaults for the main app to observe.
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

    private func handleAction(
        _ action: ShieldAction,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        switch action {
        case .primaryButtonPressed:
            // "Go Back" — dismiss the shield
            completionHandler(.close)
        case .secondaryButtonPressed:
            // "Override" — signal the main app and defer
            defaults.set(true, forKey: SharedKeys.overrideRequested)
            defaults.set(
                Date().timeIntervalSinceReferenceDate,
                forKey: SharedKeys.overrideRequestedAt
            )
            completionHandler(.defer)
        @unknown default:
            completionHandler(.close)
        }
    }
}
