import SwiftUI

/// App-wide color palette — warm, calming tones with adaptive light/dark variants.
enum HushColors {
    // MARK: - Accents

    /// Primary accent — soft sage green. Work mode, primary buttons, chart bars.
    static let sage = Color(.sage)
    /// Break accent — muted teal.
    static let teal = Color(.teal)
    /// Destructive — muted coral. Override "Break Focus", delete actions.
    static let coral = Color(.coral)
    /// Override indicator dots in stats.
    static let overrideAccent = Color(.overrideAccent)

    // MARK: - Backgrounds

    /// Main app background.
    static let background = Color(.hushBackground)
    /// Card/sheet surface.
    static let cardBackground = Color(.cardBackground)

    // MARK: - Text

    /// Primary text — never pure black or white.
    static let textPrimary = Color(.textPrimary)
    /// Secondary text — captions, labels.
    static let textSecondary = Color(.textSecondary)

    // MARK: - Ring

    /// Neutral ring track when idle.
    static let ringIdle = Color(.ringIdle)

    // MARK: - Toast

    /// Toast background.
    static let toastBackground = Color(.toastBackground)

    // MARK: - Shadow

    /// Warm shadow color.
    static let shadow = Color(.hushShadow)
}

// MARK: - Adaptive UIColor Definitions

private extension UIColor {
    static let sage = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.55, green: 0.78, blue: 0.60, alpha: 1)
            : UIColor(red: 0.45, green: 0.68, blue: 0.53, alpha: 1)
    }

    static let teal = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.48, green: 0.70, blue: 0.72, alpha: 1)
            : UIColor(red: 0.42, green: 0.64, blue: 0.63, alpha: 1)
    }

    static let coral = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.82, green: 0.50, blue: 0.42, alpha: 1)
            : UIColor(red: 0.88, green: 0.48, blue: 0.37, alpha: 1)
    }

    static let overrideAccent = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.82, green: 0.60, blue: 0.28, alpha: 1)
            : UIColor(red: 0.88, green: 0.62, blue: 0.24, alpha: 1)
    }

    static let hushBackground = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1)
            : UIColor(red: 0.98, green: 0.97, blue: 0.96, alpha: 1)
    }

    static let cardBackground = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.17, green: 0.17, blue: 0.18, alpha: 1)
            : UIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1)
    }

    static let textPrimary = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.94, green: 0.94, blue: 0.94, alpha: 1)
            : UIColor(red: 0.18, green: 0.18, blue: 0.18, alpha: 1)
    }

    static let textSecondary = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.63, green: 0.63, blue: 0.63, alpha: 1)
            : UIColor(red: 0.42, green: 0.42, blue: 0.42, alpha: 1)
    }

    static let ringIdle = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.22, green: 0.23, blue: 0.22, alpha: 1)
            : UIColor(red: 0.90, green: 0.91, blue: 0.89, alpha: 1)
    }

    static let toastBackground = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.22, green: 0.22, blue: 0.23, alpha: 0.95)
            : UIColor(red: 0.18, green: 0.20, blue: 0.18, alpha: 0.92)
    }

    static let hushShadow = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0, green: 0, blue: 0, alpha: 0.30)
            : UIColor(red: 0.30, green: 0.28, blue: 0.25, alpha: 0.08)
    }
}
