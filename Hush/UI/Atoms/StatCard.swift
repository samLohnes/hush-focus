import SwiftUI

/// A single metric card with a label and value.
struct StatCard: View {
    /// Caption-style label (e.g., "Total Focus Time").
    let label: String
    /// Display value (e.g., "3h 45m").
    let value: String
    /// Optional accent color for the value text.
    var accentColor: Color?

    var body: some View {
        VStack(alignment: .leading, spacing: HushSpacing.xs) {
            Text(label)
                .font(HushTypography.caption)
                .foregroundStyle(HushColors.textSecondary)

            Text(value)
                .font(HushTypography.title)
                .foregroundStyle(accentColor ?? HushColors.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(HushSpacing.md)
        .background(HushColors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: HushSpacing.cardRadius))
        .shadow(color: HushColors.shadow, radius: 4, y: 2)
    }
}

#Preview {
    HStack {
        StatCard(label: "Total Focus Time", value: "3h 45m")
        StatCard(label: "Overrides", value: "5", accentColor: HushColors.coral)
    }
    .padding()
    .background(HushColors.background)
}
