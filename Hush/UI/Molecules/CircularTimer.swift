import SwiftUI

/// Circular timer composing ProgressArc + TimerDigits + interval label.
struct CircularTimer: View {
    /// Remaining seconds in the current interval.
    let remainingSeconds: TimeInterval
    /// Total seconds for the current interval (used to compute progress).
    let totalSeconds: TimeInterval
    /// Color for the progress arc.
    var color: Color = HushColors.sage
    /// Optional label below the digits (e.g., "Work 2 of 4").
    var intervalLabel: String?

    var body: some View {
        ZStack {
            ProgressArc(progress: progress, color: color, lineWidth: 10)

            VStack(spacing: HushSpacing.xs) {
                TimerDigits(seconds: remainingSeconds)

                if let intervalLabel, !intervalLabel.isEmpty {
                    Text(intervalLabel)
                        .font(HushTypography.intervalLabel)
                        .foregroundStyle(HushColors.textSecondary)
                }
            }
        }
        .frame(maxWidth: 300, maxHeight: 300)
        .aspectRatio(1, contentMode: .fit)
        .animation(.linear(duration: 1), value: remainingSeconds)
    }

    private var progress: Double {
        guard totalSeconds > 0 else { return 1.0 }
        return max(0, min(1, remainingSeconds / totalSeconds))
    }
}

#Preview {
    VStack(spacing: 32) {
        CircularTimer(
            remainingSeconds: 1500,
            totalSeconds: 1500,
            color: HushColors.sage,
            intervalLabel: nil
        )
        CircularTimer(
            remainingSeconds: 842,
            totalSeconds: 1500,
            color: HushColors.sage,
            intervalLabel: "Work 2 of 4"
        )
        CircularTimer(
            remainingSeconds: 180,
            totalSeconds: 300,
            color: HushColors.teal,
            intervalLabel: "Short Break"
        )
    }
}
