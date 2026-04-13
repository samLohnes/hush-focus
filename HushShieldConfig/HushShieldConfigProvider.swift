import ManagedSettingsUI
import ManagedSettings
import UIKit

/// Customizes the shield overlay shown on blocked apps.
/// Full implementation in Task 4.
class HushShieldConfigProvider: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterial,
            title: ShieldConfiguration.Label(text: "Stay Focused", color: .label),
            subtitle: ShieldConfiguration.Label(
                text: "This app is blocked during your focus session.",
                color: .secondaryLabel
            ),
            primaryButtonLabel: ShieldConfiguration.Label(text: "Go Back", color: .white),
            primaryButtonBackgroundColor: .systemGreen,
            secondaryButtonLabel: ShieldConfiguration.Label(text: "Override", color: .systemOrange)
        )
    }
}
