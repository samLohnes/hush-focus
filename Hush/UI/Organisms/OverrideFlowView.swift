import SwiftUI

/// Full-screen overlay for the multi-step override flow.
/// Presented when SessionCoordinator.isOverrideInProgress is true.
struct OverrideFlowView: View {
    @Environment(\.scenePhase) private var scenePhase
    var coordinator: SessionCoordinator

    /// The total delay duration (captured at presentation time for the arc).
    let totalDelay: Int

    var body: some View {
        ZStack {
            // Semi-transparent blurred background
            Color.black.opacity(0.3)
                .ignoresSafeArea()
                .background(.ultraThinMaterial)

            VStack(spacing: HushSpacing.xl) {
                Spacer()

                if coordinator.isOverrideCountdownActive {
                    delayPhase
                } else {
                    confirmationPhase
                }

                Spacer()
            }
            .padding(.horizontal, HushSpacing.xl)
        }
        .interactiveDismissDisabled()
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase != .active, coordinator.isOverrideCountdownActive {
                coordinator.resetOverrideCountdown()
            }
        }
    }

    // MARK: - Delay Phase

    private var delayPhase: some View {
        OverrideCountdown(
            remaining: coordinator.overrideCountdownRemaining,
            total: totalDelay
        )
    }

    // MARK: - Confirmation Phase

    private var confirmationPhase: some View {
        VStack(spacing: HushSpacing.lg) {
            Text("Are you sure?")
                .font(HushTypography.title)

            Text("This will be logged in your stats.")
                .font(HushTypography.body)
                .foregroundStyle(HushColors.textSecondary)

            VStack(spacing: HushSpacing.md) {
                HushButton(label: "Stay Focused", variant: .primary, fullWidth: true) {
                    coordinator.cancelOverride()
                }

                HushButton(label: "Break Focus", variant: .destructive, fullWidth: true) {
                    Task { await coordinator.confirmOverride() }
                }
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.95)))
        .animation(.easeInOut(duration: 0.3), value: coordinator.isOverrideCountdownActive)
    }
}
