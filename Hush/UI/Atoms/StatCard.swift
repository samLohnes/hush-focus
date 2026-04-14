import SwiftUI

/// A single metric card with icon, label, value, and subtle accent tint.
struct StatCard: View {
    let label: String
    let value: String
    var icon: String = "chart.bar"
    var accentColor: Color?

    private var tint: Color { accentColor ?? HushColors.sage }

    var body: some View {
        VStack(alignment: .leading, spacing: HushSpacing.sm) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(tint.opacity(0.7))
                Spacer()
            }

            Text(value)
                .font(.system(size: 24, weight: .semibold, design: .rounded))
                .foregroundStyle(accentColor ?? HushColors.textPrimary)

            Text(label)
                .font(HushTypography.caption)
                .foregroundStyle(HushColors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(HushSpacing.lg)
        .background(
            ZStack {
                HushColors.cardBackground
                // Subtle accent gradient in the corner
                LinearGradient(
                    colors: [tint.opacity(0.06), .clear],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: HushSpacing.cardRadius))
        .shadow(color: HushColors.shadow, radius: 6, y: 3)
    }
}

#Preview {
    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
        StatCard(label: "Total Focus Time", value: "3h 45m", icon: "clock.fill")
        StatCard(label: "Sessions", value: "12", icon: "checkmark.circle")
        StatCard(label: "Overrides", value: "5", icon: "exclamationmark.triangle", accentColor: HushColors.coral)
        StatCard(label: "Override Rate", value: "15%", icon: "percent")
    }
    .padding()
    .background(HushColors.background)
}
