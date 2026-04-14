import SwiftUI

/// Circular arc shape with gradient stroke and soft glow behind the active portion.
struct ProgressArc: View {
    /// Progress from 0.0 (empty) to 1.0 (full circle).
    var progress: Double
    /// Primary stroke color for the active arc.
    var color: Color = HushColors.sage
    /// Line width of the arc stroke.
    var lineWidth: CGFloat = 10
    /// Whether to show the glow effect behind the arc.
    var showGlow: Bool = true

    private var clamped: CGFloat {
        CGFloat(min(max(progress, 0), 1))
    }

    var body: some View {
        ZStack {
            // Background track
            Circle()
                .stroke(HushColors.ringIdle, lineWidth: lineWidth)

            // Glow — blurred wider stroke behind the active arc
            if showGlow && progress > 0 {
                Circle()
                    .trim(from: 0, to: clamped)
                    .stroke(
                        color.opacity(0.3),
                        style: StrokeStyle(lineWidth: lineWidth + 8, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .blur(radius: 8)
            }

            // Active arc — angular gradient for dimensionality
            Circle()
                .trim(from: 0, to: clamped)
                .stroke(
                    AngularGradient(
                        colors: [color.opacity(0.6), color, color.opacity(0.85)],
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360 * Double(clamped))
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
        }
    }
}

#Preview {
    VStack(spacing: 32) {
        ProgressArc(progress: 1.0, color: HushColors.sage)
            .frame(width: 250, height: 250)
        ProgressArc(progress: 0.6, color: HushColors.sage)
            .frame(width: 250, height: 250)
        ProgressArc(progress: 0.3, color: HushColors.teal)
            .frame(width: 250, height: 250)
    }
}
