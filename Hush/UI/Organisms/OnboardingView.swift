import SwiftUI
import UserNotifications

/// Full-screen onboarding flow: tutorial pages → permissions → default profile.
struct OnboardingView: View {
    let blockingManager: any BlockingManaging
    let focusManager: any FocusManaging
    let dataManager: DataManager
    let onComplete: () -> Void

    @State private var phase: Phase = .tutorial
    @State private var currentPage = 0
    @State private var screenTimeGranted = false
    @State private var showScreenTimeDenied = false
    @State private var showFocusConfirmation = false
    @State private var showCheckmark = false

    private enum Phase {
        case tutorial
        case screenTimePermission
        case focusSetup
        case focusConfirmation
        case completing
    }

    var body: some View {
        ZStack {
            HushColors.background.ignoresSafeArea()

            VStack {
                Spacer()

                switch phase {
                case .tutorial:
                    tutorialPhase
                case .screenTimePermission:
                    screenTimePhase
                case .focusSetup:
                    focusSetupPhase
                case .focusConfirmation:
                    focusConfirmationPhase
                case .completing:
                    completingPhase
                }

                Spacer()
            }
            .animation(.easeInOut(duration: 0.3), value: phase)

            // Checkmark overlay
            if showCheckmark {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(HushColors.sage)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .interactiveDismissDisabled()
    }

    // MARK: - Phase 1: Tutorial

    private var tutorialPhase: some View {
        VStack(spacing: HushSpacing.xl) {
            TabView(selection: $currentPage) {
                tutorialPage(
                    icon: "timer",
                    title: "How Hush works",
                    text: "Hush uses a focus timer to help you work in focused intervals with breaks in between. Set a work duration, and Hush counts down. When time's up, you take a break. Repeat."
                ).tag(0)

                tutorialPage(
                    icon: "lock.shield",
                    title: "Block distractions",
                    text: "During focus time, Hush can block apps you choose — social media, games, whatever pulls you away. The apps are locked at the system level, not just hidden."
                ).tag(1)

                tutorialPage(
                    icon: "bell.slash",
                    title: "Silence notifications",
                    text: "Hush can also turn on Do Not Disturb during your focus sessions, so notifications don't break your concentration. You control which sessions use this."
                ).tag(2)

                tutorialPage(
                    icon: "hand.raised",
                    title: "You're in control",
                    text: "You can always override a block if you really need to — but Hush makes you pause and think first. Your override history is tracked so you can see your patterns over time."
                ).tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))

            if currentPage < 3 {
                HushButton(label: "Next", variant: .secondary, fullWidth: true) {
                    withAnimation { currentPage += 1 }
                }
                .padding(.horizontal, HushSpacing.xxl)
            } else {
                HushButton(label: "Get Started", variant: .primary, fullWidth: true) {
                    phase = .screenTimePermission
                }
                .padding(.horizontal, HushSpacing.xxl)
            }
        }
    }

    private func tutorialPage(icon: String, title: String, text: String) -> some View {
        VStack(spacing: HushSpacing.lg) {
            Image(systemName: icon)
                .font(.system(size: 80))
                .foregroundStyle(HushColors.sage)

            Text(title)
                .font(HushTypography.heading)
                .foregroundStyle(HushColors.textPrimary)

            Text(text)
                .font(HushTypography.body)
                .foregroundStyle(HushColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, HushSpacing.xxl)
        }
    }

    // MARK: - Phase 2a: Screen Time Permission

    private var screenTimePhase: some View {
        VStack(spacing: HushSpacing.xl) {
            if showScreenTimeDenied {
                deniedCard
            } else {
                PermissionRequestCard(
                    iconName: "lock.shield.fill",
                    title: "Screen Time Access",
                    description: "To block apps during focus sessions, Hush needs Screen Time access. This lets Hush temporarily lock the apps you choose.",
                    buttonLabel: "Allow Screen Time Access"
                ) {
                    requestScreenTime()
                }
            }
        }
    }

    private var deniedCard: some View {
        VStack(spacing: HushSpacing.xl) {
            Image(systemName: "lock.shield")
                .font(.system(size: 60))
                .foregroundStyle(HushColors.textSecondary)

            Text("No problem — you can use the timer without app blocking. You can enable this later in Settings.")
                .font(HushTypography.body)
                .foregroundStyle(HushColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, HushSpacing.xxl)

            HushButton(label: "Continue", variant: .secondary, fullWidth: true) {
                phase = .focusSetup
            }
            .padding(.horizontal, HushSpacing.xxl)
        }
    }

    // MARK: - Phase 2b: Focus Setup

    private var focusSetupPhase: some View {
        PermissionRequestCard(
            iconName: "bell.slash.fill",
            title: "Silence notifications",
            description: "To silence notifications during focus sessions, create a Focus called 'Hush' in your iPhone's Settings. This lets Hush turn on Do Not Disturb automatically when you start a session.",
            buttonLabel: "Open Focus Settings",
            action: { openFocusSettings() },
            secondaryButtonLabel: "Skip for now",
            secondaryAction: { completeOnboarding() }
        )
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            if phase == .focusSetup {
                phase = .focusConfirmation
            }
        }
    }

    // MARK: - Phase 2c: Focus Confirmation

    private var focusConfirmationPhase: some View {
        VStack(spacing: HushSpacing.xl) {
            Image(systemName: "bell.slash.fill")
                .font(.system(size: 60))
                .foregroundStyle(HushColors.sage)

            Text("Did you create the Hush Focus?")
                .font(HushTypography.heading)
                .foregroundStyle(HushColors.textPrimary)

            VStack(spacing: HushSpacing.md) {
                HushButton(label: "Yes, it's set up", variant: .primary, fullWidth: true) {
                    var fm = focusManager
                    fm.isSetUp = true
                    showCheckmarkThenComplete()
                }

                HushButton(label: "Not yet", variant: .secondary, fullWidth: true) {
                    completeOnboarding()
                }
            }
            .padding(.horizontal, HushSpacing.xxl)
        }
    }

    // MARK: - Phase 3: Completing

    private var completingPhase: some View {
        ProgressView()
            .tint(HushColors.sage)
    }

    // MARK: - Actions

    private func requestScreenTime() {
        Task {
            let granted = await blockingManager.requestAuthorization()
            screenTimeGranted = granted
            if granted {
                showCheckmarkAnimation {
                    phase = .focusSetup
                }
            } else {
                showScreenTimeDenied = true
            }
        }
    }

    @MainActor
    private func openFocusSettings() {
        guard let url = URL(string: "App-prefs:FOCUS") else { return }
        UIApplication.shared.open(url)
    }

    private func showCheckmarkThenComplete() {
        showCheckmarkAnimation {
            completeOnboarding()
        }
    }

    private func showCheckmarkAnimation(then: @escaping () -> Void) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
            showCheckmark = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            withAnimation { showCheckmark = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                then()
            }
        }
    }

    private func completeOnboarding() {
        phase = .completing

        // Request notification permission now so the shield extension
        // can send override bridge notifications later
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }

        Task {
            // Create default Classic profile
            let profile = try? await dataManager.createProfile(
                name: "Classic",
                workDurationSeconds: 1500,
                shortBreakDurationSeconds: 300,
                longBreakDurationSeconds: 900,
                cyclesBeforeLongBreak: 4
            )
            if let profile {
                try? await dataManager.setActiveProfile(id: profile.id)
            }
            onComplete()
        }
    }
}
