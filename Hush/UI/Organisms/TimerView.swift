import SwiftUI
import SwiftData

/// The complete Timer tab — idle, active (work/break), and completion states.
struct TimerView: View {
    @Environment(\.modelContext) private var modelContext
    var coordinator: SessionCoordinator

    @Query(sort: \TimerProfile.createdAt) private var profiles: [TimerProfile]
    @State private var showProfilePicker = false
    @State private var showStopConfirmation = false
    @State private var showBlockingToast = false
    @State private var showFocusToast = false
    @State private var activeProfileId: UUID?
    @State private var hasShownToasts = false

    var body: some View {
        ZStack {
            HushColors.background.ignoresSafeArea()

            VStack(spacing: HushSpacing.lg) {
                switch coordinator.currentTimerState {
                case .idle:
                    idleView
                case .working:
                    activeWorkView
                case .shortBreak, .longBreak:
                    activeBreakView
                case .completed:
                    completionView
                }
            }
            .padding(.horizontal, HushSpacing.md)
            .animation(.easeInOut(duration: 0.3), value: coordinator.currentTimerState)
        }
        .toast(isPresented: $showBlockingToast, message: "App blocking is off. Go to Profiles → ⚙️ to enable.")
        .toast(isPresented: $showFocusToast, message: "Do Not Disturb is off. Go to Profiles → ⚙️ to enable.")
        .sheet(isPresented: $showStopConfirmation) {
            stopConfirmationSheet
                .presentationDetents([.height(220)])
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: .init(
            get: { coordinator.isOverrideInProgress },
            set: { if !$0 { coordinator.cancelOverride() } }
        )) {
            OverrideFlowView(
                coordinator: coordinator,
                totalDelay: 15
            )
        }
        .onAppear {
            if activeProfileId == nil {
                activeProfileId = profiles.first?.id
            }
            showPermissionToasts()
        }
    }

    // MARK: - Idle State

    private var idleView: some View {
        VStack(spacing: HushSpacing.lg) {
            profileSelector
                .padding(.top, HushSpacing.xl)

            Spacer()

            if let profile = activeProfile {
                CircularTimer(
                    remainingSeconds: TimeInterval(profile.workDurationSeconds),
                    totalSeconds: TimeInterval(profile.workDurationSeconds),
                    color: HushColors.ringIdle
                )

                cycleSummary(for: profile)
            }

            Spacer()

            HushButton(label: "Start Focus", variant: .primary, fullWidth: true) {
                startSession()
            }
            .padding(.bottom, HushSpacing.lg)
        }
    }

    // MARK: - Active Work State

    private var activeWorkView: some View {
        VStack(spacing: HushSpacing.lg) {
            activeHeader
                .padding(.top, HushSpacing.xl)

            Spacer()

            CircularTimer(
                remainingSeconds: coordinator.remainingSeconds,
                totalSeconds: activeWorkDuration,
                color: HushColors.sage,
                intervalLabel: coordinator.currentIntervalLabel
            )

            Text("Stay focused. Your apps are blocked.")
                .font(HushTypography.body)
                .foregroundStyle(HushColors.textSecondary)

            Spacer()

            VStack(spacing: HushSpacing.sm) {
                Button {
                    coordinator.beginOverrideFlow()
                } label: {
                    Text("Override Block")
                        .font(HushTypography.caption)
                        .foregroundStyle(HushColors.textSecondary.opacity(0.6))
                }

                HushButton(label: "Stop Session", variant: .secondary) {
                    showStopConfirmation = true
                }
            }
            .padding(.bottom, HushSpacing.lg)
        }
    }

    // MARK: - Active Break State

    private var activeBreakView: some View {
        VStack(spacing: HushSpacing.lg) {
            activeHeader
                .padding(.top, HushSpacing.xl)

            Spacer()

            CircularTimer(
                remainingSeconds: coordinator.remainingSeconds,
                totalSeconds: activeBreakDuration,
                color: HushColors.teal,
                intervalLabel: coordinator.currentIntervalLabel
            )

            Text("Take a breather. Your apps are available.")
                .font(HushTypography.body)
                .foregroundStyle(HushColors.textSecondary)

            Spacer()

            HushButton(label: "Stop Session", variant: .secondary) {
                showStopConfirmation = true
            }
            .padding(.bottom, HushSpacing.lg)
        }
    }

    // MARK: - Completion State

    private var completionView: some View {
        VStack(spacing: HushSpacing.lg) {
            Spacer()
                .frame(height: HushSpacing.xl)

            Spacer()

            VStack(spacing: HushSpacing.md) {
                Text("Session Complete!")
                    .font(HushTypography.title)

                let totalMinutes = coordinator.engine.elapsedWorkSeconds / 60
                Text("You focused for \(totalMinutes) minutes.")
                    .font(HushTypography.body)
                    .foregroundStyle(HushColors.textSecondary)

                Text("\(coordinator.engine.totalIntervals) intervals completed")
                    .font(HushTypography.caption)
                    .foregroundStyle(HushColors.textSecondary)
            }
            .padding(HushSpacing.xl)
            .background(HushColors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: .black.opacity(0.05), radius: 8, y: 4)

            Spacer()

            HushButton(label: "Done", variant: .primary, fullWidth: true) {
                HushHaptics.success()
            }
            .padding(.bottom, HushSpacing.lg)
        }
    }

    // MARK: - Subviews

    private var profileSelector: some View {
        Button {
            showProfilePicker = true
        } label: {
            HStack(spacing: HushSpacing.xs) {
                Text(activeProfile?.name ?? "No Profile")
                    .font(HushTypography.heading)
                Image(systemName: "chevron.down")
                    .font(.caption)
            }
            .foregroundStyle(HushColors.textPrimary)
        }
        .popover(isPresented: $showProfilePicker) {
            profileList
                .presentationCompactAdaptation(.popover)
        }
    }

    private var profileList: some View {
        List(profiles) { profile in
            Button {
                activeProfileId = profile.id
                showProfilePicker = false
            } label: {
                HStack {
                    Text(profile.name)
                        .foregroundStyle(HushColors.textPrimary)
                    Spacer()
                    if profile.id == activeProfileId {
                        Image(systemName: "checkmark")
                            .foregroundStyle(HushColors.sage)
                    }
                }
            }
        }
        .frame(minWidth: 250, minHeight: 200)
    }

    private var stopConfirmationSheet: some View {
        VStack(spacing: HushSpacing.lg) {
            Text("End this session early?")
                .font(HushTypography.heading)
                .foregroundStyle(HushColors.textPrimary)

            Text("Your progress will be saved.")
                .font(HushTypography.body)
                .foregroundStyle(HushColors.textSecondary)

            VStack(spacing: HushSpacing.md) {
                HushButton(label: "End Session", variant: .destructive, fullWidth: true) {
                    showStopConfirmation = false
                    Task { await coordinator.stop() }
                }
                HushButton(label: "Keep Going", variant: .primary, fullWidth: true) {
                    showStopConfirmation = false
                }
            }
        }
        .padding(HushSpacing.xl)
        .background(HushColors.background)
    }

    private var activeHeader: some View {
        Text(activeProfile?.name ?? "")
            .font(HushTypography.body)
            .foregroundStyle(HushColors.textSecondary)
    }

    private func cycleSummary(for profile: TimerProfile) -> some View {
        let work = profile.workDurationSeconds / 60
        let shortBreak = profile.shortBreakDurationSeconds / 60
        let longBreak = profile.longBreakDurationSeconds / 60
        let cycles = profile.cyclesBeforeLongBreak
        return Text("\(work) min work → \(shortBreak) min break → ×\(cycles) → \(longBreak) min long break")
            .font(HushTypography.caption)
            .foregroundStyle(HushColors.textSecondary)
            .multilineTextAlignment(.center)
    }

    // MARK: - Computed Properties

    private var activeProfile: TimerProfile? {
        profiles.first { $0.id == activeProfileId } ?? profiles.first
    }

    private var activeWorkDuration: TimeInterval {
        guard let profile = activeProfile else { return 1500 }
        return TimeInterval(profile.workDurationSeconds)
    }

    private var activeBreakDuration: TimeInterval {
        guard let profile = activeProfile else { return 300 }
        switch coordinator.currentTimerState {
        case .longBreak:
            return TimeInterval(profile.longBreakDurationSeconds)
        default:
            return TimeInterval(profile.shortBreakDurationSeconds)
        }
    }

    // MARK: - Actions

    private func startSession() {
        guard let profile = activeProfile else { return }
        HushHaptics.impact()
        Task { await coordinator.start(profile: profile) }
    }

    private func showPermissionToasts() {
        guard !hasShownToasts else { return }
        hasShownToasts = true

        if !coordinator.blockingManager.isAuthorized {
            withAnimation {
                showBlockingToast = true
            }
        }
        if !coordinator.focusManager.isSetUp {
            let delay: TimeInterval = showBlockingToast ? 4 : 0
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                withAnimation {
                    showFocusToast = true
                }
            }
        }
    }
}
