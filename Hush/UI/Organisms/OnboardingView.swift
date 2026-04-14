import SwiftUI
import UserNotifications
import FamilyControls

/// Full-screen onboarding — one continuous swipeable flow from story through permissions.
struct OnboardingView: View {
    let blockingManager: any BlockingManaging
    let dataManager: DataManager
    let onComplete: () -> Void

    @State private var currentPage = 0
    @State private var screenTimeGranted = false
    @State private var showScreenTimeDenied = false
    @State private var showCheckmark = false
    @State private var isCompleting = false
    @State private var appSelection = FamilyActivitySelection()
    @State private var showAppPicker = false

    /// Total pages: 4 tutorial + 1 permission + 1 app selection = 6
    private let totalPages = 6

    // Background tints that shift as you progress — neutral to sage
    private let pageTints: [Color] = [
        .clear,
        Color(red: 0.45, green: 0.68, blue: 0.53).opacity(0.02),
        Color(red: 0.45, green: 0.68, blue: 0.53).opacity(0.04),
        Color(red: 0.45, green: 0.68, blue: 0.53).opacity(0.06),
        Color(red: 0.45, green: 0.68, blue: 0.53).opacity(0.08),
        Color(red: 0.45, green: 0.68, blue: 0.53).opacity(0.10),
    ]

    var body: some View {
        ZStack {
            // Progressive background tint
            HushColors.background.ignoresSafeArea()
            pageTints[min(currentPage, pageTints.count - 1)]
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.5), value: currentPage)

            if isCompleting {
                completingView
            } else {
                VStack(spacing: 0) {
                    // Page content
                    TabView(selection: $currentPage) {
                        // Tutorial pages
                        storyPage(
                            icon: "timer",
                            decorationIcon: "circle.dotted",
                            title: "Focused intervals",
                            text: "Work in timed blocks with breaks in between. Hush counts down — when time's up, you rest. Then go again.",

                        ).tag(0)

                        storyPage(
                            icon: "lock.shield.fill",
                            decorationIcon: "app.badge",
                            title: "Real app blocking",
                            text: "Choose which apps to lock during focus time. They're blocked at the system level — not just hidden, actually locked.",

                        ).tag(1)

                        storyPage(
                            icon: "bell.slash.fill",
                            decorationIcon: "moon.stars",
                            title: "Silence everything",
                            text: "Hush can activate Do Not Disturb automatically. No buzzing, no banners — just you and your work.",

                        ).tag(2)

                        storyPage(
                            icon: "hand.raised.fill",
                            decorationIcon: "chart.line.uptrend.xyaxis",
                            title: "You stay in control",
                            text: "Need to check something? You can override a block — but Hush makes you pause first. Your patterns are tracked so you can learn from them.",

                        ).tag(3)

                        // Permission pages — same visual language
                        screenTimePage.tag(4)
                        appSelectionPage.tag(5)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))

                    // Custom page indicator + action button
                    VStack(spacing: HushSpacing.xl) {
                        pageIndicator

                        actionButton
                            .padding(.horizontal, HushSpacing.xl)
                    }
                    .padding(.bottom, HushSpacing.xxl)
                }
            }

            // Checkmark overlay
            if showCheckmark {
                checkmarkOverlay
            }
        }
        .interactiveDismissDisabled()
    }

    // MARK: - Story Pages

    private func storyPage(
        icon: String,
        decorationIcon: String,
        title: String,
        text: String
    ) -> some View {
        VStack(spacing: HushSpacing.xl) {
            Spacer()

            ZStack {
                Circle()
                    .fill(HushColors.sage.opacity(0.06))
                    .frame(width: 180, height: 180)

                Image(systemName: decorationIcon)
                    .font(.system(size: 32, weight: .light))
                    .foregroundStyle(HushColors.sage.opacity(0.2))
                    .offset(x: 55, y: -55)

                Image(systemName: icon)
                    .font(.system(size: 52, weight: .light))
                    .foregroundStyle(HushColors.sage)
            }

            VStack(spacing: HushSpacing.md) {
                Text(title)
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .foregroundStyle(HushColors.textPrimary)

                Text(text)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(HushColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, HushSpacing.xl)
            }

            Spacer()
            Spacer()
        }
    }

    // MARK: - Screen Time Permission Page

    private var screenTimePage: some View {
        let denied = showScreenTimeDenied
        let accent = denied ? HushColors.textSecondary : HushColors.sage

        return VStack(spacing: HushSpacing.xl) {
            Spacer()

            ZStack {
                Circle()
                    .fill(accent.opacity(0.06))
                    .frame(width: 180, height: 180)
                Image(systemName: denied ? "lock.shield" : "lock.shield.fill")
                    .font(.system(size: 52, weight: .light))
                    .foregroundStyle(denied ? accent.opacity(0.5) : accent)
            }

            VStack(spacing: HushSpacing.md) {
                Text(denied ? "No problem" : "Enable app blocking")
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .foregroundStyle(HushColors.textPrimary)

                Text(denied
                     ? "You can use the timer without app blocking.\nEnable Screen Time later in Settings."
                     : "Hush needs Screen Time access to lock apps during focus sessions. This stays on your device — nothing is shared.")
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(HushColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, HushSpacing.xl)
            }

            Spacer()
            Spacer()
        }
    }

    // MARK: - App Selection Page

    private var appSelectionPage: some View {
        VStack(spacing: HushSpacing.xl) {
            Spacer()

            ZStack {
                Circle()
                    .fill(HushColors.sage.opacity(0.06))
                    .frame(width: 180, height: 180)
                Image(systemName: "app.badge.checkmark")
                    .font(.system(size: 52, weight: .light))
                    .foregroundStyle(HushColors.sage)
            }

            VStack(spacing: HushSpacing.md) {
                Text("Choose apps to block")
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .foregroundStyle(HushColors.textPrimary)

                Text("Select the apps you want Hush to block during focus sessions. You can change this anytime in Profiles.")
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(HushColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, HushSpacing.xl)

                Text("Important: Do not select Hush itself — this could prevent you from managing your sessions.")
                    .font(HushTypography.caption)
                    .foregroundStyle(HushColors.coral)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, HushSpacing.xl)

                if appSelectionCount > 0 {
                    Text("\(appSelectionCount) app\(appSelectionCount == 1 ? "" : "s") selected")
                        .font(HushTypography.caption)
                        .foregroundStyle(HushColors.sage)
                }
            }

            Spacer()
            Spacer()
        }
        .familyActivityPicker(isPresented: $showAppPicker, selection: $appSelection)
    }

    private var appSelectionCount: Int {
        appSelection.applicationTokens.count + appSelection.categoryTokens.count
    }

    // MARK: - Page Indicator

    private var pageIndicator: some View {
        HStack(spacing: 8) {
            ForEach(0..<totalPages, id: \.self) { index in
                Capsule()
                    .fill(index == currentPage ? HushColors.sage : HushColors.sage.opacity(0.2))
                    .frame(width: index == currentPage ? 24 : 8, height: 8)
                    .animation(.easeInOut(duration: 0.3), value: currentPage)
            }
        }
    }

    // MARK: - Action Button

    @ViewBuilder
    private var actionButton: some View {
        switch currentPage {
        case 0...2:
            HushButton(label: "Next", variant: .secondary, fullWidth: true) {
                withAnimation { currentPage += 1 }
            }
        case 3:
            HushButton(label: "Get Started", variant: .primary, fullWidth: true) {
                withAnimation { currentPage = 4 }
            }
        case 4:
            // Screen Time permission
            if showScreenTimeDenied {
                HushButton(label: "Continue", variant: .secondary, fullWidth: true) {
                    completeOnboarding()
                }
            } else {
                HushButton(label: "Allow Screen Time", variant: .primary, fullWidth: true) {
                    requestScreenTime()
                }
            }
        case 5:
            // App selection (only reachable if Screen Time granted)
            VStack(spacing: HushSpacing.md) {
                HushButton(label: "Select Apps", variant: .primary, fullWidth: true) {
                    showAppPicker = true
                }
                HushButton(label: appSelectionCount > 0 ? "Continue" : "Skip for now", variant: appSelectionCount > 0 ? .primary : .secondary, fullWidth: true) {
                    completeOnboarding()
                }
            }
        default:
            EmptyView()
        }
    }

    // MARK: - Completing

    private var completingView: some View {
        VStack(spacing: HushSpacing.lg) {
            Spacer()
            ProgressView()
                .tint(HushColors.sage)
            Text("Setting things up...")
                .font(HushTypography.caption)
                .foregroundStyle(HushColors.textSecondary)
            Spacer()
        }
    }

    // MARK: - Checkmark Overlay

    private var checkmarkOverlay: some View {
        ZStack {
            Color.black.opacity(0.1).ignoresSafeArea()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(HushColors.sage)
                .transition(.scale.combined(with: .opacity))
        }
    }

    // MARK: - Actions

    private func requestScreenTime() {
        Task {
            let granted = await blockingManager.requestAuthorization()
            screenTimeGranted = granted
            if granted {
                showCheckmarkAnimation {
                    withAnimation { currentPage = 5 }
                }
            } else {
                showScreenTimeDenied = true
            }
        }
    }


    private func showCheckmarkAnimation(then: @escaping () -> Void) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
            showCheckmark = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            withAnimation { showCheckmark = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { then() }
        }
    }

    private func completeOnboarding() {
        isCompleting = true
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }

        // Encode app selection if any apps were chosen
        let blockedAppsData: Data? = appSelectionCount > 0
            ? try? JSONEncoder().encode(appSelection)
            : nil

        Task {
            let profile = try? await dataManager.createProfile(
                name: "Classic",
                workDurationSeconds: 1500,
                shortBreakDurationSeconds: 300,
                longBreakDurationSeconds: 900,
                cyclesBeforeLongBreak: 4,
                blockedApps: blockedAppsData
            )
            if let profile {
                try? await dataManager.setActiveProfile(id: profile.id)
            }
            onComplete()
        }
    }
}
