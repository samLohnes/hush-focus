import UIKit

/// App-wide haptic feedback helpers.
enum HushHaptics {
    /// Light tap for button presses.
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    /// Medium impact for state transitions (start/stop session).
    static func impact() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    /// Success notification (session complete).
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
