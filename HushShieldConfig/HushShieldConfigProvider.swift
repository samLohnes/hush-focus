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
        // Adaptive colors matching HushColors palette
        let bgColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1)
                : UIColor(red: 0.98, green: 0.97, blue: 0.96, alpha: 1)
        }
        let titleColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.94, green: 0.94, blue: 0.94, alpha: 1)
                : UIColor(red: 0.18, green: 0.18, blue: 0.18, alpha: 1)
        }
        let subtitleColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.63, green: 0.63, blue: 0.63, alpha: 1)
                : UIColor(red: 0.42, green: 0.42, blue: 0.42, alpha: 1)
        }
        let sageColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.55, green: 0.78, blue: 0.60, alpha: 1)
                : UIColor(red: 0.45, green: 0.68, blue: 0.53, alpha: 1)
        }
        let coralColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.82, green: 0.50, blue: 0.42, alpha: 1)
                : UIColor(red: 0.88, green: 0.48, blue: 0.37, alpha: 1)
        }

        return ShieldConfiguration(
            backgroundBlurStyle: .systemThickMaterial,
            backgroundColor: bgColor,
            icon: UIImage(systemName: "timer"),
            title: ShieldConfiguration.Label(
                text: "This app is blocked during your focus session.",
                color: titleColor
            ),
            subtitle: ShieldConfiguration.Label(
                text: "Stay focused — you've got this.",
                color: subtitleColor
            ),
            primaryButtonLabel: ShieldConfiguration.Label(text: "Go Back", color: .white),
            primaryButtonBackgroundColor: sageColor,
            secondaryButtonLabel: ShieldConfiguration.Label(
                text: "Request Override",
                color: coralColor
            )
        )
    }
}
