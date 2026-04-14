import SwiftUI

/// Full-screen override flow — feels like the timer screen shifted into a reflective mode.
struct OverrideFlowView: View {
    @Environment(\.scenePhase) private var scenePhase
    var coordinator: SessionCoordinator
    let totalDelay: Int

    var body: some View {
        ZStack {
            // Match the app background — not a dark overlay
            HushColors.background.ignoresSafeArea()

            // Subtle warm gradient overlay for atmosphere
            LinearGradient(
                colors: [
                    HushColors.coral.opacity(0.04),
                    HushColors.background,
                    HushColors.coral.opacity(0.02)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                if coordinator.isOverrideCountdownActive {
                    delayPhase
                        .transition(.opacity)
                } else {
                    confirmationPhase
                        .transition(.opacity.combined(with: .scale(scale: 0.97)))
                }

                Spacer()

                // Subtle hint that this is a pause, not a dead end
                if coordinator.isOverrideCountdownActive {
                    Text("Navigating away will reset the timer.")
                        .font(HushTypography.caption)
                        .foregroundStyle(HushColors.textSecondary.opacity(0.4))
                        .padding(.bottom, HushSpacing.xl)
                }
            }
            .padding(.horizontal, HushSpacing.xl)
        }
        .animation(.easeInOut(duration: 0.4), value: coordinator.isOverrideCountdownActive)
        .interactiveDismissDisabled()
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase != .active, coordinator.isOverrideInProgress {
                // Dismiss the flow but keep the shared defaults flag so it
                // restarts fresh on foreground return
                coordinator.dismissOverrideForBackground()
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
        VStack(spacing: HushSpacing.xxl) {
            VStack(spacing: HushSpacing.md) {
                Text("Are you sure?")
                    .font(HushTypography.title)
                    .foregroundStyle(HushColors.textPrimary)

                Text("Apps will unblock for this interval.\nBlocking resumes on your next work period.")
                    .font(HushTypography.body)
                    .foregroundStyle(HushColors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: HushSpacing.md) {
                HushButton(label: "Stay Focused", variant: .primary, fullWidth: true) {
                    coordinator.cancelOverride()
                }

                Button {
                    HushHaptics.overrideConfirmed()
                    Task { await coordinator.confirmOverride() }
                } label: {
                    Text("Break Focus")
                        .font(HushTypography.body)
                        .foregroundStyle(HushColors.coral)
                }
                .padding(.top, HushSpacing.sm)
            }
        }
    }
}
