import ManagedSettingsUI
import ManagedSettings
import UIKit
import Foundation

/// Customizes the shield overlay shown on blocked apps during focus sessions.
class HushShieldConfigProvider: ShieldConfigurationDataSource {
    private let defaults = SharedKeys.sharedDefaults

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        makeConfiguration()
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        makeConfiguration()
    }

    /// Builds the shield configuration with Hush branding and remaining time.
    private func makeConfiguration() -> ShieldConfiguration {
        let subtitle = remainingTimeText()

        return ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterial,
            backgroundColor: UIColor(red: 0.96, green: 0.97, blue: 0.95, alpha: 1.0),
            title: ShieldConfiguration.Label(
                text: "This app is blocked during your focus session.",
                color: UIColor(red: 0.2, green: 0.25, blue: 0.2, alpha: 1.0)
            ),
            subtitle: subtitle.map {
                ShieldConfiguration.Label(
                    text: $0,
                    color: .secondaryLabel
                )
            },
            primaryButtonLabel: ShieldConfiguration.Label(text: "Go Back", color: .white),
            primaryButtonBackgroundColor: UIColor(red: 0.45, green: 0.68, blue: 0.53, alpha: 1.0),
            secondaryButtonLabel: ShieldConfiguration.Label(
                text: "Override",
                color: UIColor(red: 0.85, green: 0.5, blue: 0.45, alpha: 1.0)
            )
        )
    }

    /// Computes remaining time text from the shared interval end time.
    private func remainingTimeText() -> String? {
        let endInterval = defaults.double(forKey: SharedKeys.currentIntervalEndTime)
        guard endInterval > 0 else { return nil }

        let endTime = Date(timeIntervalSinceReferenceDate: endInterval)
        let remaining = endTime.timeIntervalSince(Date())
        guard remaining > 0 else { return nil }

        let minutes = Int(remaining) / 60
        let seconds = Int(remaining) % 60
        return "\(minutes):\(String(format: "%02d", seconds)) remaining"
    }
}
