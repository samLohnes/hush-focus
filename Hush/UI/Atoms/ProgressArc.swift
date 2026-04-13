import SwiftUI

/// Circular arc shape that fills based on a progress value (0.0–1.0).
struct ProgressArc: View {
    /// Progress from 0.0 (empty) to 1.0 (full circle).
    var progress: Double
    /// Stroke color for the active arc.
    var color: Color = HushColors.sage
    /// Line width of the arc stroke.
    var lineWidth: CGFloat = 10

    var body: some View {
        ZStack {
            // Background track
            Circle()
                .stroke(HushColors.ringIdle, lineWidth: lineWidth)

            // Active arc
            Circle()
                .trim(from: 0, to: CGFloat(min(max(progress, 0), 1)))
                .stroke(
                    color,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
        }
    }
}

#Preview {
    VStack(spacing: 32) {
        ProgressArc(progress: 1.0, color: HushColors.sage)
            .frame(width: 200, height: 200)
        ProgressArc(progress: 0.6, color: HushColors.sage)
            .frame(width: 200, height: 200)
        ProgressArc(progress: 0.3, color: HushColors.teal)
            .frame(width: 200, height: 200)
    }
}
