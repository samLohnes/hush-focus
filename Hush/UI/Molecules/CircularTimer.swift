import SwiftUI

/// Circular timer composing ProgressArc + TimerDigits + interval label.
/// Pulses subtly when the color changes (interval transition).
struct CircularTimer: View {
    let remainingSeconds: TimeInterval
    let totalSeconds: TimeInterval
    var color: Color = HushColors.sage
    var intervalLabel: String?

    @State private var pulseScale: CGFloat = 1.0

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
        .scaleEffect(pulseScale)
        .frame(maxWidth: 300, maxHeight: 300)
        .aspectRatio(1, contentMode: .fit)
        .animation(.linear(duration: 1), value: remainingSeconds)
        .onChange(of: color.description) { _, _ in
            // Pulse on interval transition (color change)
            withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
                pulseScale = 1.03
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                    pulseScale = 1.0
                }
            }
        }
    }

    private var progress: Double {
        guard totalSeconds > 0 else { return 1.0 }
        return max(0, min(1, remainingSeconds / totalSeconds))
    }
}

#Preview {
    VStack(spacing: 32) {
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
