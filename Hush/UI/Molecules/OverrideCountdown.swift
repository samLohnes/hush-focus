import SwiftUI

/// Countdown display for the override delay phase.
/// Composes a depleting ProgressArc + TimerDigits + messaging.
struct OverrideCountdown: View {
    /// Seconds remaining in the countdown.
    let remaining: Int
    /// Total seconds the countdown started at.
    let total: Int

    var body: some View {
        VStack(spacing: HushSpacing.lg) {
            ZStack {
                ProgressArc(
                    progress: progress,
                    color: HushColors.coral.opacity(0.6),
                    lineWidth: 8
                )

                TimerDigits(seconds: TimeInterval(remaining))
            }
            .frame(width: 180, height: 180)
            .animation(.linear(duration: 1), value: remaining)

            Text("Wait \(remaining) seconds to confirm\nyou want to break focus.")
                .font(HushTypography.body)
                .foregroundStyle(HushColors.textSecondary)
                .multilineTextAlignment(.center)
        }
    }

    private var progress: Double {
        guard total > 0 else { return 0 }
        return Double(remaining) / Double(total)
    }
}

#Preview {
    OverrideCountdown(remaining: 10, total: 15)
        .padding()
}
