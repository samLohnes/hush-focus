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

            if coordinator.currentTimerState == .completed {
                completionView
                    .padding(.horizontal, HushSpacing.md)
            } else {
                GeometryReader { geo in
                    ZStack {
                        // Timer pinned at 35% from top — stays fixed across all states
                        VStack(spacing: HushSpacing.lg) {
                            timerSection
                                .padding(.horizontal, HushSpacing.xl)
                            queueSection
                        }
                        .position(x: geo.size.width / 2, y: geo.size.height * 0.40)

                        // Top section
                        VStack {
                            topSection
                                .padding(.top, HushSpacing.lg)
                            Spacer()
                        }

                        // Bottom section
                        VStack {
                            Spacer()
                            bottomSection
                                .padding(.bottom, HushSpacing.lg)
                        }
                    }
                }
                .padding(.horizontal, HushSpacing.md)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: coordinator.currentTimerState)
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

    // MARK: - Layout Sections

    @ViewBuilder
    private var topSection: some View {
        switch coordinator.currentTimerState {
        case .idle:
            profileSelector
        default:
            activeHeader
        }
    }

    @ViewBuilder
    private var timerSection: some View {
        if let profile = activeProfile {
            switch coordinator.currentTimerState {
            case .idle:
                CircularTimer(
                    remainingSeconds: TimeInterval(profile.workDurationSeconds),
                    totalSeconds: TimeInterval(profile.workDurationSeconds),
                    color: HushColors.ringIdle
                )
            case .working:
                CircularTimer(
                    remainingSeconds: coordinator.remainingSeconds,
                    totalSeconds: activeWorkDuration,
                    color: HushColors.sage,
                    intervalLabel: coordinator.currentIntervalLabel
                )
            case .shortBreak, .longBreak:
                CircularTimer(
                    remainingSeconds: coordinator.remainingSeconds,
                    totalSeconds: activeBreakDuration,
                    color: HushColors.teal,
                    intervalLabel: coordinator.currentIntervalLabel
                )
            case .completed:
                EmptyView()
            }
        }
    }

    @ViewBuilder
    private var queueSection: some View {
        if let profile = activeProfile {
            IntervalQueue(
                totalCycles: profile.cyclesBeforeLongBreak,
                currentIndex: queueIndex
            )
        }
    }

    @ViewBuilder
    private var bottomSection: some View {
        switch coordinator.currentTimerState {
        case .idle:
            HushButton(label: "Start Focus", variant: .primary, fullWidth: true) {
                startSession()
            }
        case .working:
            VStack(spacing: HushSpacing.sm) {
                Text("Stay focused. Your apps are blocked.")
                    .font(HushTypography.caption)
                    .foregroundStyle(HushColors.textSecondary)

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
        case .shortBreak, .longBreak:
            VStack(spacing: HushSpacing.sm) {
                Text("Take a breather. Your apps are available.")
                    .font(HushTypography.caption)
                    .foregroundStyle(HushColors.textSecondary)

                HushButton(label: "Stop Session", variant: .secondary) {
                    showStopConfirmation = true
                }
            }
        case .completed:
            EmptyView()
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

    // MARK: - Computed Properties

    /// Maps the current timer state to a 0-based index in the interval queue.
    /// Queue layout: [W1, SB, W2, SB, ..., W(n), LB] — each cycle has 2 entries.
    private var queueIndex: Int? {
        switch coordinator.currentTimerState {
        case .idle, .completed:
            return nil
        case .working(let interval):
            return (interval - 1) * 2
        case .shortBreak:
            let workInterval = coordinator.engine.currentIntervalNumber
            return (workInterval - 1) * 2 + 1
        case .longBreak:
            guard let profile = activeProfile else { return nil }
            return (profile.cyclesBeforeLongBreak - 1) * 2 + 1
        }
    }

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
