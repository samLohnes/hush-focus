import UIKit

/// App-wide haptic feedback helpers.
enum HushHaptics {
    /// Light tap for any button press.
    static func buttonTap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    /// Alias for buttonTap — used in existing atoms.
    static func tap() { buttonTap() }

    /// Medium impact for timer state changes, profile switch.
    static func stateTransition() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    /// Alias for stateTransition — used in existing code.
    static func impact() { stateTransition() }

    /// Success notification for full session completion.
    static func sessionComplete() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    /// Alias for sessionComplete.
    static func success() { sessionComplete() }

    /// Warning notification for override confirmed.
    static func overrideConfirmed() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}
