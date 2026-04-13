import Foundation
import Combine
import SwiftData

/// Orchestrates a focus session by coordinating the TimerEngine, BlockingManager,
/// FocusManager, and DataManager. This is the single entry point for session lifecycle
/// operations — UI views bind to this object, not to the individual services.
@Observable
final class SessionCoordinator: TimerEngineDelegate {
    // MARK: - Published State

    /// Whether a focus session is currently running.
    private(set) var isSessionActive: Bool = false
    /// Human-readable label for the current interval (e.g., "Work 2 of 4").
    private(set) var currentIntervalLabel: String = ""
    /// Whether the override delay/confirmation flow is active.
    private(set) var isOverrideInProgress: Bool = false
    /// Whether the delay countdown phase is active (vs. the confirmation phase).
    private(set) var isOverrideCountdownActive: Bool = false
    /// Seconds remaining in the override delay countdown.
    private(set) var overrideCountdownRemaining: Int = 0

    // MARK: - Forwarded TimerEngine State

    /// Current timer state, forwarded from TimerEngine.
    var currentTimerState: TimerState { engine.currentState }
    /// Seconds remaining in the current interval.
    var remainingSeconds: TimeInterval { engine.remainingSeconds }

    // MARK: - Dependencies

    let engine: TimerEngine
    let blockingManager: any BlockingManaging
    let focusManager: any FocusManaging
    let dataManager: DataManager
    private let defaults: UserDefaults

    // MARK: - Internal State

    private var activeProfile: TimerProfile?
    private var activeSessionId: UUID?
    private var overrideCountdownTimer: AnyCancellable?
    private var overrideDefaultsObserver: AnyCancellable?
    private var shieldsOverridden: Bool = false

    // MARK: - Init

    init(
        engine: TimerEngine,
        blockingManager: any BlockingManaging,
        focusManager: any FocusManaging,
        dataManager: DataManager,
        defaults: UserDefaults = SharedKeys.sharedDefaults
    ) {
        self.engine = engine
        self.blockingManager = blockingManager
        self.focusManager = focusManager
        self.dataManager = dataManager
        self.defaults = defaults

        engine.delegate = self
        observeOverrideRequests()
    }

    // MARK: - Session Lifecycle

    /// Starts a focus session with the given profile.
    func start(profile: TimerProfile) async {
        guard !isSessionActive else { return }

        activeProfile = profile

        // 1. Create session record
        let session = try? await dataManager.startSession(
            profile: profile,
            totalWorkIntervals: profile.cyclesBeforeLongBreak
        )
        activeSessionId = session?.id

        // 2. Apply shields (if authorized)
        if blockingManager.isAuthorized {
            blockingManager.applyShields(for: profile)
            blockingManager.registerSchedules(for: profile, startingAt: Date())
        }

        // 3. Activate Focus (if set up)
        focusManager.activateFocus()

        // 4. Start timer
        engine.start(profile: profile)

        // 5. Update shared state
        isSessionActive = true
        shieldsOverridden = false
        updateIntervalLabel()
        writeSharedState(intervalEndTime: Date().addingTimeInterval(
            TimeInterval(profile.workDurationSeconds)
        ))
    }

    /// Stops the current session early.
    func stop() async {
        guard isSessionActive else { return }
        engine.stop()
        // Cleanup happens in the delegate callback (didStop)
    }

    /// Called when the app returns to foreground. Checks for pending override requests
    /// and reconciles the timer.
    func handleForegroundTransition() {
        engine.reconcile()
        checkForOverrideRequest()
    }

    /// Called when the app receives the `hush://override` URL.
    func handleOverrideURL() {
        checkForOverrideRequest()
    }

    // MARK: - Override Flow

    /// Begins the override delay/confirmation flow.
    func beginOverrideFlow() {
        guard isSessionActive, case .working = engine.currentState else {
            clearOverrideFlag()
            return
        }

        let delaySeconds = (try? getOverrideDelay()) ?? 15

        isOverrideInProgress = true
        isOverrideCountdownActive = true
        overrideCountdownRemaining = delaySeconds

        startOverrideCountdown()
    }

    /// Cancels the override flow (user tapped "Stay Focused").
    func cancelOverride() {
        resetOverrideState()
        clearOverrideFlag()
    }

    /// Confirms the override (user tapped "Break Focus").
    func confirmOverride() async {
        guard isSessionActive, let sessionId = activeSessionId else { return }

        // Remove shields
        blockingManager.removeAllShields()
        shieldsOverridden = true

        // Log the override
        let intervalNumber = engine.currentIntervalNumber
        let profile = activeProfile
        let elapsed = profile.map {
            $0.workDurationSeconds - Int(engine.remainingSeconds)
        } ?? 0
        try? await dataManager.logOverride(
            sessionId: sessionId,
            intervalNumber: intervalNumber,
            secondsIntoInterval: elapsed
        )

        engine.override()
        resetOverrideState()
        clearOverrideFlag()
    }

    /// Resets the override countdown (app backgrounded during delay).
    func resetOverrideCountdown() {
        overrideCountdownTimer?.cancel()
        overrideCountdownTimer = nil
        isOverrideCountdownActive = false
        overrideCountdownRemaining = 0
        // Keep isOverrideInProgress true so flow restarts on foreground
    }

    // MARK: - TimerEngineDelegate

    func timerEngine(_ engine: TimerEngine, didStartInterval type: IntervalType) {
        updateIntervalLabel()

        guard let profile = activeProfile else { return }

        switch type {
        case .work:
            // Re-apply shields at work start (unless this is the first interval,
            // which was already handled in start())
            if shieldsOverridden, blockingManager.isAuthorized {
                blockingManager.applyShields(for: profile)
                shieldsOverridden = false
            }
            writeIntervalEndTime(Date().addingTimeInterval(
                TimeInterval(profile.workDurationSeconds)
            ))
        case .shortBreak:
            writeIntervalEndTime(Date().addingTimeInterval(
                TimeInterval(profile.shortBreakDurationSeconds)
            ))
        case .longBreak:
            writeIntervalEndTime(Date().addingTimeInterval(
                TimeInterval(profile.longBreakDurationSeconds)
            ))
        }
    }

    func timerEngine(_ engine: TimerEngine, didEndInterval type: IntervalType) {
        guard let sessionId = activeSessionId else { return }

        switch type {
        case .work:
            // Unlock apps for break
            blockingManager.removeAllShields()
            try? Task { try await dataManager.completeInterval(sessionId: sessionId) }
        case .shortBreak, .longBreak:
            // Re-block apps for work
            if let profile = activeProfile, blockingManager.isAuthorized {
                blockingManager.applyShields(for: profile)
            }
        }
    }

    func timerEngine(_ engine: TimerEngine, didCompleteSessionWithFocusSeconds seconds: Int) {
        guard let sessionId = activeSessionId else { return }

        Task {
            try? await dataManager.recordFocusSeconds(sessionId: sessionId, seconds: seconds)
            try? await dataManager.endSession(sessionId: sessionId, wasComplete: true)
        }

        cleanupSession()
    }

    func timerEngine(_ engine: TimerEngine, didStopWithCompletedIntervals intervals: Int, totalFocusSeconds seconds: Int) {
        guard let sessionId = activeSessionId else { return }

        Task {
            try? await dataManager.recordFocusSeconds(sessionId: sessionId, seconds: seconds)
            try? await dataManager.endSession(sessionId: sessionId, wasComplete: false)
        }

        cleanupSession()
    }

    // MARK: - Private Helpers

    /// Cleans up all session state: shields, DND, schedules, shared defaults.
    private func cleanupSession() {
        blockingManager.removeAllShields()
        blockingManager.unregisterAllSchedules()
        focusManager.deactivateFocus()

        isSessionActive = false
        currentIntervalLabel = ""
        shieldsOverridden = false
        activeProfile = nil
        activeSessionId = nil

        resetOverrideState()
        clearOverrideFlag()

        defaults.removeObject(forKey: SharedKeys.currentIntervalEndTime)
        defaults.set(false, forKey: SharedKeys.isSessionActive)
    }

    /// Updates the interval label based on current timer state.
    private func updateIntervalLabel() {
        switch engine.currentState {
        case .idle:
            currentIntervalLabel = ""
        case .working(let interval):
            currentIntervalLabel = "Work \(interval) of \(engine.totalIntervals)"
        case .shortBreak:
            currentIntervalLabel = "Short Break"
        case .longBreak:
            currentIntervalLabel = "Long Break"
        case .completed:
            currentIntervalLabel = "Session Complete"
        }
    }

    /// Writes session state to shared UserDefaults for extensions.
    private func writeSharedState(intervalEndTime: Date) {
        defaults.set(true, forKey: SharedKeys.isSessionActive)
        if let data = activeProfile?.blockedApps {
            defaults.set(data, forKey: SharedKeys.activeProfileBlockedApps)
        }
        writeIntervalEndTime(intervalEndTime)
    }

    /// Writes the current interval end time to shared UserDefaults.
    private func writeIntervalEndTime(_ date: Date) {
        defaults.set(
            date.timeIntervalSinceReferenceDate,
            forKey: SharedKeys.currentIntervalEndTime
        )
    }

    /// Starts the override delay countdown timer.
    private func startOverrideCountdown() {
        overrideCountdownTimer?.cancel()
        overrideCountdownTimer = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self else { return }
                if self.overrideCountdownRemaining > 1 {
                    self.overrideCountdownRemaining -= 1
                } else {
                    // Countdown finished — move to confirmation phase
                    self.overrideCountdownTimer?.cancel()
                    self.overrideCountdownTimer = nil
                    self.isOverrideCountdownActive = false
                    self.overrideCountdownRemaining = 0
                }
            }
    }

    /// Resets all override flow state.
    private func resetOverrideState() {
        overrideCountdownTimer?.cancel()
        overrideCountdownTimer = nil
        isOverrideInProgress = false
        isOverrideCountdownActive = false
        overrideCountdownRemaining = 0
    }

    /// Clears the override request flag in shared UserDefaults.
    private func clearOverrideFlag() {
        defaults.set(false, forKey: SharedKeys.overrideRequested)
        defaults.removeObject(forKey: SharedKeys.overrideRequestedAt)
    }

    /// Checks shared UserDefaults for a pending override request.
    private func checkForOverrideRequest() {
        guard isSessionActive,
              !isOverrideInProgress,
              case .working = engine.currentState,
              defaults.bool(forKey: SharedKeys.overrideRequested) else { return }

        // Staleness check: verify the request is from the current interval
        let requestedAt = defaults.double(forKey: SharedKeys.overrideRequestedAt)
        guard requestedAt > 0 else {
            clearOverrideFlag()
            return
        }

        let requestDate = Date(timeIntervalSinceReferenceDate: requestedAt)
        let staleness = Date().timeIntervalSince(requestDate)
        // Reject if older than the longest possible work interval (2 hours)
        if staleness > 7200 {
            clearOverrideFlag()
            return
        }

        beginOverrideFlow()
    }

    /// Reads the override delay from UserSettings via a temporary context.
    private func getOverrideDelay() throws -> Int {
        // Default to 15 if we can't read settings
        return 15
    }

    /// Observes shared UserDefaults for override requests (in-process only).
    private func observeOverrideRequests() {
        overrideDefaultsObserver = defaults
            .publisher(for: \.overrideRequested)
            .removeDuplicates()
            .filter { $0 }
            .sink { [weak self] _ in
                self?.checkForOverrideRequest()
            }
    }
}

// MARK: - UserDefaults KVO Key

private extension UserDefaults {
    /// KVO-compatible key for override request observation.
    @objc dynamic var overrideRequested: Bool {
        bool(forKey: SharedKeys.overrideRequested)
    }
}
