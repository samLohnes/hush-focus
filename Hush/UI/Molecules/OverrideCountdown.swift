import SwiftUI

/// Countdown display for the override delay phase.
/// Uses the same ring style as the main timer for visual continuity.
struct OverrideCountdown: View {
    let remaining: Int
    let total: Int

    var body: some View {
        VStack(spacing: HushSpacing.xl) {
            ZStack {
                // Outer glow ring — subtle warmth
                Circle()
                    .stroke(HushColors.coral.opacity(0.08), lineWidth: 24)

                ProgressArc(
                    progress: progress,
                    color: HushColors.coral.opacity(0.7),
                    lineWidth: 10
                )

                VStack(spacing: HushSpacing.xs) {
                    Text("\(remaining)")
                        .font(.system(size: 56, weight: .ultraLight, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(HushColors.textPrimary)
                        .contentTransition(.numericText())

                    Text("seconds")
                        .font(HushTypography.caption)
                        .foregroundStyle(HushColors.textSecondary)
                }
            }
            .frame(maxWidth: 220, maxHeight: 220)
            .aspectRatio(1, contentMode: .fit)
            .animation(.linear(duration: 1), value: remaining)

            Text("Take a moment before you decide.")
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
    ZStack {
        HushColors.background.ignoresSafeArea()
        OverrideCountdown(remaining: 10, total: 15)
    }
}
