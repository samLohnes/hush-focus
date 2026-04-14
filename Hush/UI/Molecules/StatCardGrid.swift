import SwiftUI

/// 2x2 grid of StatCard atoms displaying session statistics.
struct StatCardGrid: View {
    let stats: SessionStats

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            StatCard(
                label: "Focus Time",
                value: formattedFocusTime,
                icon: "clock.fill"
            )
            StatCard(
                label: "Completed",
                value: "\(stats.sessionsCompleted)",
                icon: "checkmark.circle"
            )
            StatCard(
                label: "Overrides",
                value: "\(stats.overrideCount)",
                icon: "arrow.uturn.backward",
                accentColor: stats.overrideCount > 0 ? HushColors.coral : nil
            )
            StatCard(
                label: "Override Rate",
                value: formattedOverrideRate,
                icon: "percent"
            )
        }
    }

    private var formattedFocusTime: String {
        let totalMinutes = stats.totalFocusSeconds / 60
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }

    private var formattedOverrideRate: String {
        guard stats.totalWorkIntervals > 0 else { return "—" }
        return "\(Int(stats.overrideRate))%"
    }
}

#Preview {
    StatCardGrid(stats: SessionStats(
        totalFocusSeconds: 13500,
        sessionsCompleted: 5,
        sessionsAbandoned: 1,
        overrideCount: 3,
        totalWorkIntervals: 20
    ))
    .padding()
    .background(HushColors.background)
}
