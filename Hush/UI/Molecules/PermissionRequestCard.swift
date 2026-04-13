import SwiftUI

/// Icon + explanation text + action button for a single permission request step.
struct PermissionRequestCard: View {
    let iconName: String
    let title: String
    let description: String
    let buttonLabel: String
    let action: () -> Void
    var secondaryButtonLabel: String?
    var secondaryAction: (() -> Void)?

    var body: some View {
        VStack(spacing: HushSpacing.xl) {
            Image(systemName: iconName)
                .font(.system(size: 60))
                .foregroundStyle(HushColors.sage)

            VStack(spacing: HushSpacing.sm) {
                Text(title)
                    .font(HushTypography.heading)
                    .foregroundStyle(HushColors.textPrimary)

                Text(description)
                    .font(HushTypography.body)
                    .foregroundStyle(HushColors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: HushSpacing.md) {
                HushButton(label: buttonLabel, variant: .primary, fullWidth: true, action: action)

                if let secondaryButtonLabel, let secondaryAction {
                    HushButton(
                        label: secondaryButtonLabel,
                        variant: .secondary,
                        fullWidth: true,
                        action: secondaryAction
                    )
                }
            }
        }
        .padding(.horizontal, HushSpacing.xxl)
    }
}
