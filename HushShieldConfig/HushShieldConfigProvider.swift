import ManagedSettingsUI
import ManagedSettings
import UIKit

/// Customizes the shield overlay shown on blocked apps during focus sessions.
class HushShieldConfigProvider: ShieldConfigurationDataSource {

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        customShield()
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        customShield()
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        customShield()
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        customShield()
    }

    private func customShield() -> ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: .systemThickMaterial,
            backgroundColor: UIColor(red: 0.96, green: 0.97, blue: 0.95, alpha: 1.0),
            icon: UIImage(systemName: "moon.fill"),
            title: ShieldConfiguration.Label(
                text: "This app is blocked during your focus session.",
                color: UIColor(red: 0.2, green: 0.25, blue: 0.2, alpha: 1.0)
            ),
            subtitle: ShieldConfiguration.Label(
                text: "Stay focused — you've got this.",
                color: .secondaryLabel
            ),
            primaryButtonLabel: ShieldConfiguration.Label(text: "Go Back", color: .white),
            primaryButtonBackgroundColor: UIColor(red: 0.45, green: 0.68, blue: 0.53, alpha: 1.0),
            secondaryButtonLabel: ShieldConfiguration.Label(
                text: "Override → Open Hush",
                color: UIColor(red: 0.85, green: 0.5, blue: 0.45, alpha: 1.0)
            )
        )
    }
}
