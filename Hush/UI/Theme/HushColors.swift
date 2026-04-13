import SwiftUI

/// App-wide color palette — soft, calming tones.
enum HushColors {
    /// Primary accent — muted sage green. Used for work intervals and primary buttons.
    static let sage = Color(red: 0.45, green: 0.68, blue: 0.53)
    /// Break accent — muted teal. Used for break intervals.
    static let teal = Color(red: 0.40, green: 0.63, blue: 0.65)
    /// Destructive/override accent — muted coral.
    static let coral = Color(red: 0.85, green: 0.50, blue: 0.45)
    /// Neutral background for the timer ring when idle.
    static let ringIdle = Color(red: 0.88, green: 0.90, blue: 0.87)
    /// Background tint for the overall view.
    static let background = Color(red: 0.97, green: 0.98, blue: 0.96)
    /// Secondary text color.
    static let textSecondary = Color(red: 0.45, green: 0.50, blue: 0.45)
    /// Toast background.
    static let toastBackground = Color(red: 0.20, green: 0.25, blue: 0.20)
}
