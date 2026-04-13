import SwiftUI

/// App-wide typography system.
enum HushTypography {
    /// Large countdown digits.
    static let timerDigits = Font.system(size: 56, weight: .light, design: .monospaced)
    /// Section/screen titles.
    static let title = Font.system(size: 22, weight: .semibold, design: .rounded)
    /// Body text.
    static let body = Font.system(size: 16, weight: .regular, design: .rounded)
    /// Captions and labels.
    static let caption = Font.system(size: 13, weight: .regular, design: .rounded)
    /// Button labels.
    static let button = Font.system(size: 17, weight: .semibold, design: .rounded)
    /// Interval labels (e.g., "Work 2 of 4").
    static let intervalLabel = Font.system(size: 15, weight: .medium, design: .rounded)
}
