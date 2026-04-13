import SwiftUI

/// Large monospaced countdown display (e.g., "18:42").
struct TimerDigits: View {
    /// Remaining seconds to display.
    let seconds: TimeInterval

    var body: some View {
        Text(formatted)
            .font(HushTypography.timerDisplay)
            .foregroundStyle(HushColors.textPrimary)
            .contentTransition(.numericText())
    }

    private var formatted: String {
        let total = max(0, Int(seconds))
        let m = total / 60
        let s = total % 60
        return String(format: "%d:%02d", m, s)
    }
}

#Preview {
    VStack {
        TimerDigits(seconds: 1542)
        TimerDigits(seconds: 62)
        TimerDigits(seconds: 5)
    }
}
