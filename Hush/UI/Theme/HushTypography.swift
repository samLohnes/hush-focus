import SwiftUI

/// App-wide typography system — SF Pro Rounded throughout for warmth.
enum HushTypography {
    /// Large screen titles (28pt semibold).
    static let title = Font.system(size: 28, weight: .semibold, design: .rounded)
    /// Section headings (22pt medium).
    static let heading = Font.system(size: 22, weight: .medium, design: .rounded)
    /// Body text (16pt regular).
    static let body = Font.system(size: 16, weight: .regular, design: .rounded)
    /// Captions and labels (13pt regular).
    static let caption = Font.system(size: 13, weight: .regular, design: .rounded)
    /// Button labels (17pt semibold).
    static let button = Font.system(size: 17, weight: .semibold, design: .rounded)
    /// Interval labels, e.g. "Work 2 of 4" (15pt medium).
    static let intervalLabel = Font.system(size: 15, weight: .medium, design: .rounded)
    /// Large countdown digits (48pt light, monospaced).
    static let timerDisplay = Font.system(size: 48, weight: .light, design: .rounded)
        .monospacedDigit()
    /// Smaller countdown digits for override flow (32pt light, monospaced).
    static let timerDisplaySmall = Font.system(size: 32, weight: .light, design: .rounded)
        .monospacedDigit()
}
