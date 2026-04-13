import SwiftUI

/// List row displaying a profile's name, cycle summary, blocked app count, and active indicator.
struct ProfileRow: View {
    let profile: TimerProfile
    var isActive: Bool = false

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: HushSpacing.xs) {
                Text(profile.name)
                    .font(HushTypography.body)

                HStack(spacing: HushSpacing.sm) {
                    Text(cycleSummary)
                        .font(HushTypography.caption)
                        .foregroundStyle(HushColors.textSecondary)

                    Text(blockedAppsSummary)
                        .font(HushTypography.caption)
                        .foregroundStyle(HushColors.textSecondary)
                }
            }

            Spacer()

            if isActive {
                Image(systemName: "checkmark")
                    .foregroundStyle(HushColors.sage)
                    .font(.body.weight(.semibold))
            }
        }
        .padding(.vertical, HushSpacing.xs)
    }

    private var cycleSummary: String {
        let w = profile.workDurationSeconds / 60
        let sb = profile.shortBreakDurationSeconds / 60
        let lb = profile.longBreakDurationSeconds / 60
        let c = profile.cyclesBeforeLongBreak
        return "\(w)/\(sb)/\(lb) ×\(c)"
    }

    private var blockedAppsSummary: String {
        guard profile.blockedApps != nil else { return "No apps blocked" }
        return "Apps blocked"
    }
}
