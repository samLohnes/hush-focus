import Foundation
import Combine

// MARK: - TimeProvider Protocol

/// Abstracts the system clock for testability.
protocol TimeProvider: Sendable {
    /// Returns the current date/time.
    func now() -> Date
}

/// Production time provider using the system clock.
struct SystemTimeProvider: TimeProvider {
    func now() -> Date { Date() }
}

// MARK: - Interval & State Types

/// The type of interval within a focus session.
enum IntervalType: Equatable {
    case work(number: Int)
    case shortBreak
    case longBreak
}

/// The current state of the timer engine.
enum TimerState: Equatable {
    case idle
    case working(interval: Int)
    case shortBreak
    case longBreak
    case completed
}

// MARK: - Delegate Protocol

/// Callbacks fired by the timer engine at key moments.
/// Implementers should not retain strong references to the engine.
protocol TimerEngineDelegate: AnyObject {
    /// Called when a new interval begins.
    func timerEngine(_ engine: TimerEngine, didStartInterval type: IntervalType)
    /// Called when an interval ends.
    func timerEngine(_ engine: TimerEngine, didEndInterval type: IntervalType)
    /// Called when the full session completes all cycles.
    func timerEngine(_ engine: TimerEngine, didCompleteSessionWithFocusSeconds seconds: Int)
    /// Called when the session is stopped early.
    func timerEngine(_ engine: TimerEngine, didStopWithCompletedIntervals intervals: Int, totalFocusSeconds seconds: Int)
}

// MARK: - TimerEngine

/// Core timer state machine managing work/break/long-break intervals.
///
/// Does not manage shields or Focus mode — it fires delegate callbacks
/// and the SessionCoordinator handles side effects.
@Observable
final class TimerEngine {
    // MARK: - Published State

    /// Current state of the engine.
    private(set) var currentState: TimerState = .idle
    /// Seconds remaining in the current interval.
    private(set) var remainingSeconds: TimeInterval = 0
    /// Current work interval number (1-based).
    private(set) var currentIntervalNumber: Int = 0
    /// Total work intervals in this session.
    private(set) var totalIntervals: Int = 0
    /// Total seconds spent in work intervals so far.
    private(set) var elapsedWorkSeconds: Int = 0
    /// Whether the current work interval has been overridden.
    private(set) var currentIntervalOverridden: Bool = false

    // MARK: - Dependencies

    weak var delegate: TimerEngineDelegate?
    private let timeProvider: TimeProvider

    // MARK: - Internal State

    private var profile: TimerProfile?
    private var intervalStartTime: Date?
    private var intervalDuration: TimeInterval = 0
    private var completedWorkIntervals: Int = 0
    private var tickCount: Int = 0
    private var timerCancellable: AnyCancellable?

    // MARK: - Init

    init(timeProvider: TimeProvider = SystemTimeProvider()) {
        self.timeProvider = timeProvider
    }

    // MARK: - Public Methods

    /// Begins the first work interval using the given profile.
    func start(profile: TimerProfile) {
        guard currentState == .idle else { return }

        self.profile = profile
        self.totalIntervals = profile.cyclesBeforeLongBreak
        self.currentIntervalNumber = 1
        self.completedWorkIntervals = 0
        self.elapsedWorkSeconds = 0
        self.currentIntervalOverridden = false

        startInterval(.work(number: 1))
    }

    /// Ends the session immediately and resets to idle.
    func stop() {
        guard currentState != .idle, currentState != .completed else { return }

        // Accumulate any partial work seconds from the current interval
        if case .working = currentState, let startTime = intervalStartTime {
            let elapsed = Int(timeProvider.now().timeIntervalSince(startTime))
            elapsedWorkSeconds += elapsed
        }

        let focusSeconds = elapsedWorkSeconds
        let completed = completedWorkIntervals

        cancelTimer()
        resetState()

        delegate?.timerEngine(self, didStopWithCompletedIntervals: completed, totalFocusSeconds: focusSeconds)
    }

    /// Marks the current work interval as overridden.
    func override() {
        guard case .working = currentState else { return }
        currentIntervalOverridden = true
    }

    /// Reconciles timer state after returning from background.
    /// Call this from `sceneDidBecomeActive` or similar.
    func reconcile() {
        guard currentState != .idle, currentState != .completed,
              let startTime = intervalStartTime else { return }

        let elapsed = timeProvider.now().timeIntervalSince(startTime)
        let remaining = intervalDuration - elapsed

        if remaining <= 0 {
            finishCurrentInterval()
        } else {
            remainingSeconds = round(remaining)
        }
    }

    // MARK: - Timer Tick

    /// Advances the timer by one tick. Called by the Combine timer or directly in tests.
    func tick() {
        guard currentState != .idle, currentState != .completed,
              let startTime = intervalStartTime else { return }

        tickCount += 1

        // Every 30 ticks, correct against wall-clock to prevent drift
        if tickCount % 30 == 0 {
            let elapsed = timeProvider.now().timeIntervalSince(startTime)
            let remaining = intervalDuration - elapsed
            if remaining <= 0 {
                finishCurrentInterval()
                return
            }
            remainingSeconds = round(remaining)
        } else {
            if remainingSeconds <= 1 {
                finishCurrentInterval()
                return
            }
            remainingSeconds -= 1
        }
    }

    // MARK: - Interval Management

    /// Starts a new interval of the given type.
    private func startInterval(_ type: IntervalType) {
        guard let profile else { return }

        switch type {
        case .work(let number):
            currentState = .working(interval: number)
            currentIntervalNumber = number
            intervalDuration = TimeInterval(profile.workDurationSeconds)
            currentIntervalOverridden = false
        case .shortBreak:
            currentState = .shortBreak
            intervalDuration = TimeInterval(profile.shortBreakDurationSeconds)
        case .longBreak:
            currentState = .longBreak
            intervalDuration = TimeInterval(profile.longBreakDurationSeconds)
        }

        remainingSeconds = intervalDuration
        intervalStartTime = timeProvider.now()
        tickCount = 0

        startTimer()
        delegate?.timerEngine(self, didStartInterval: type)
    }

    /// Completes the current interval and advances to the next one.
    private func finishCurrentInterval() {
        guard let profile else { return }

        let endedType: IntervalType

        switch currentState {
        case .working(let interval):
            endedType = .work(number: interval)

            // Accumulate work seconds for the completed interval
            elapsedWorkSeconds += profile.workDurationSeconds
            completedWorkIntervals += 1

            cancelTimer()
            delegate?.timerEngine(self, didEndInterval: endedType)

            // Determine next interval
            if completedWorkIntervals >= profile.cyclesBeforeLongBreak {
                // All work intervals done — long break
                startInterval(.longBreak)
            } else {
                // More work intervals remain — short break
                startInterval(.shortBreak)
            }

        case .shortBreak:
            endedType = .shortBreak
            cancelTimer()
            delegate?.timerEngine(self, didEndInterval: endedType)

            // Next work interval
            let nextNumber = completedWorkIntervals + 1
            startInterval(.work(number: nextNumber))

        case .longBreak:
            endedType = .longBreak
            cancelTimer()
            delegate?.timerEngine(self, didEndInterval: endedType)

            // Session complete
            let focusSeconds = elapsedWorkSeconds
            currentState = .completed
            remainingSeconds = 0
            delegate?.timerEngine(self, didCompleteSessionWithFocusSeconds: focusSeconds)

        case .idle, .completed:
            return
        }
    }

    // MARK: - Timer Control

    /// Starts the Combine timer that fires once per second.
    private func startTimer() {
        cancelTimer()
        timerCancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.tick()
            }
    }

    /// Cancels the active Combine timer.
    private func cancelTimer() {
        timerCancellable?.cancel()
        timerCancellable = nil
    }

    /// Resets all state to idle.
    private func resetState() {
        currentState = .idle
        remainingSeconds = 0
        currentIntervalNumber = 0
        totalIntervals = 0
        elapsedWorkSeconds = 0
        completedWorkIntervals = 0
        tickCount = 0
        currentIntervalOverridden = false
        intervalStartTime = nil
        intervalDuration = 0
        profile = nil
    }
}
