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

    private var isActive: Bool {
        switch coordinator.currentTimerState {
        case .working, .shortBreak, .longBreak: true
        default: false
        }
    }

    var body: some View {
        ZStack {
            HushColors.background.ignoresSafeArea()

            if coordinator.currentTimerState == .completed {
                completionView
                    .padding(.horizontal, HushSpacing.md)
            } else {
                GeometryReader { geo in
                    ZStack {
                        // Timer + queue — pinned to stable vertical center
                        VStack(spacing: HushSpacing.xl) {
                            timerSection
                                .padding(.horizontal, HushSpacing.xl)
                            queueSection
                        }
                        .position(x: geo.size.width / 2, y: geo.size.height * 0.40)

                        // Profile name — top left, quiet
                        VStack {
                            HStack {
                                profileLabel
                                    .padding(.top, HushSpacing.lg)
                                    .padding(.leading, HushSpacing.xs)
                                Spacer()
                            }
                            Spacer()
                        }

                        // Bottom actions — single line for active, full button for idle
                        VStack {
                            Spacer()
                            bottomActions
                                .padding(.bottom, HushSpacing.xl)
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

    // MARK: - Profile Label

    @ViewBuilder
    private var profileLabel: some View {
        if isActive {
            // Dimmed, non-interactive during session
            Text(activeProfile?.name ?? "")
                .font(HushTypography.body)
                .foregroundStyle(HushColors.textSecondary.opacity(0.6))
        } else {
            // Tappable selector in idle
            Button {
                showProfilePicker = true
            } label: {
                HStack(spacing: HushSpacing.xs) {
                    Text(activeProfile?.name ?? "No Profile")
                        .font(HushTypography.body)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .medium))
                }
                .foregroundStyle(HushColors.textPrimary)
            }
            .sheet(isPresented: $showProfilePicker) {
                profilePickerSheet
                    .presentationDetents([.medium, .fraction(0.4)])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    // MARK: - Timer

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

    // MARK: - Interval Queue

    @ViewBuilder
    private var queueSection: some View {
        if let profile = activeProfile {
            IntervalQueue(
                totalCycles: profile.cyclesBeforeLongBreak,
                currentIndex: queueIndex
            )
        }
    }

    // MARK: - Bottom Actions

    @ViewBuilder
    private var bottomActions: some View {
        switch coordinator.currentTimerState {
        case .idle:
            HushButton(label: "Start Focus", variant: .primary, fullWidth: true) {
                startSession()
            }
        case .working:
            HStack(spacing: HushSpacing.xl) {
                Button {
                    showStopConfirmation = true
                } label: {
                    Text("Stop")
                        .font(HushTypography.body)
                        .foregroundStyle(HushColors.textSecondary)
                }

                Button {
                    coordinator.beginOverrideFlow()
                } label: {
                    Text("Override")
                        .font(HushTypography.caption)
                        .foregroundStyle(HushColors.textSecondary.opacity(0.4))
                }
            }
        case .shortBreak, .longBreak:
            Button {
                showStopConfirmation = true
            } label: {
                Text("Stop")
                    .font(HushTypography.body)
                    .foregroundStyle(HushColors.textSecondary)
            }
        case .completed:
            EmptyView()
        }
    }

    // MARK: - Completion

    private var completionView: some View {
        VStack(spacing: HushSpacing.lg) {
            Spacer()

            VStack(spacing: HushSpacing.md) {
                Text("Session Complete!")
                    .font(HushTypography.title)
                    .foregroundStyle(HushColors.textPrimary)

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
            .clipShape(RoundedRectangle(cornerRadius: HushSpacing.cardRadius))
            .shadow(color: HushColors.shadow, radius: 8, y: 4)

            Spacer()

            HushButton(label: "Done", variant: .primary, fullWidth: true) {
                HushHaptics.success()
            }
            .padding(.bottom, HushSpacing.lg)
        }
    }

    // MARK: - Stop Confirmation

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

    // MARK: - Profile Picker Sheet

    private var profilePickerSheet: some View {
        VStack(spacing: 0) {
            Text("Select Profile")
                .font(HushTypography.heading)
                .foregroundStyle(HushColors.textPrimary)
                .padding(.top, HushSpacing.lg)
                .padding(.bottom, HushSpacing.md)

            ScrollView {
                VStack(spacing: HushSpacing.sm) {
                    ForEach(profiles) { profile in
                        Button {
                            activeProfileId = profile.id
                            showProfilePicker = false
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(profile.name)
                                        .font(HushTypography.body)
                                        .foregroundStyle(HushColors.textPrimary)

                                    let w = profile.workDurationSeconds / 60
                                    let sb = profile.shortBreakDurationSeconds / 60
                                    let c = profile.cyclesBeforeLongBreak
                                    Text("\(w) min · \(sb) min break · \(c) cycles")
                                        .font(HushTypography.caption)
                                        .foregroundStyle(HushColors.textSecondary)
                                }

                                Spacer()

                                if profile.id == activeProfileId {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(HushColors.sage)
                                        .font(.system(size: 20))
                                } else {
                                    Circle()
                                        .stroke(HushColors.textSecondary.opacity(0.3), lineWidth: 1.5)
                                        .frame(width: 20, height: 20)
                                }
                            }
                            .padding(.horizontal, HushSpacing.lg)
                            .padding(.vertical, HushSpacing.md)
                            .background(
                                profile.id == activeProfileId
                                    ? HushColors.sage.opacity(0.06)
                                    : Color.clear
                            )
                            .clipShape(RoundedRectangle(cornerRadius: HushSpacing.cardRadius))
                        }
                        .buttonStyle(ScaleButtonStyle())
                    }
                }
                .padding(.horizontal, HushSpacing.md)
            }
        }
        .background(HushColors.background)
    }

    // MARK: - Computed Properties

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
            withAnimation { showBlockingToast = true }
        }
        if !coordinator.focusManager.isSetUp {
            let delay: TimeInterval = showBlockingToast ? 4 : 0
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                withAnimation { showFocusToast = true }
            }
        }
    }
}
