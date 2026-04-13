import Testing
import Foundation
import SwiftData

// MARK: - Mock TimeProvider

/// A controllable time provider for testing. Advance `currentTime` to simulate elapsed time.
final class MockTimeProvider: TimeProvider, @unchecked Sendable {
    var currentTime: Date

    init(start: Date = Date(timeIntervalSinceReferenceDate: 0)) {
        self.currentTime = start
    }

    func now() -> Date { currentTime }

    /// Advances the mock clock by the given number of seconds.
    func advance(by seconds: TimeInterval) {
        currentTime = currentTime.addingTimeInterval(seconds)
    }
}

// MARK: - Mock Delegate

/// Records all delegate callbacks for assertions.
final class MockTimerDelegate: TimerEngineDelegate {
    var startedIntervals: [IntervalType] = []
    var endedIntervals: [IntervalType] = []
    var completedFocusSeconds: Int?
    var stoppedCompletedIntervals: Int?
    var stoppedFocusSeconds: Int?

    func timerEngine(_ engine: TimerEngine, didStartInterval type: IntervalType) {
        startedIntervals.append(type)
    }

    func timerEngine(_ engine: TimerEngine, didEndInterval type: IntervalType) {
        endedIntervals.append(type)
    }

    func timerEngine(_ engine: TimerEngine, didCompleteSessionWithFocusSeconds seconds: Int) {
        completedFocusSeconds = seconds
    }

    func timerEngine(_ engine: TimerEngine, didStopWithCompletedIntervals intervals: Int, totalFocusSeconds seconds: Int) {
        stoppedCompletedIntervals = intervals
        stoppedFocusSeconds = seconds
    }
}

// MARK: - Test Helpers

/// Creates a TimerProfile with the given durations (in seconds) for testing.
private func makeTestProfile(
    work: Int = 10,
    shortBreak: Int = 5,
    longBreak: Int = 8,
    cycles: Int = 4
) -> TimerProfile {
    TimerProfile(
        name: "Test",
        workDurationSeconds: work,
        shortBreakDurationSeconds: shortBreak,
        longBreakDurationSeconds: longBreak,
        cyclesBeforeLongBreak: cycles
    )
}

/// Runs one full interval by advancing time past its duration and ticking.
private func completeCurrentInterval(engine: TimerEngine, time: MockTimeProvider, duration: Int) {
    time.advance(by: TimeInterval(duration))
    engine.tick()
}

// MARK: - Basic State Tests

@Suite("TimerEngine State")
struct TimerEngineStateTests {

    @Test("Starts in idle state")
    func startsIdle() {
        let engine = TimerEngine(timeProvider: MockTimeProvider())
        #expect(engine.currentState == .idle)
        #expect(engine.remainingSeconds == 0)
    }

    @Test("Start transitions to working state")
    func startTransitionsToWorking() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        let profile = makeTestProfile()

        engine.start(profile: profile)

        #expect(engine.currentState == .working(interval: 1))
        #expect(engine.remainingSeconds == 10)
        #expect(engine.currentIntervalNumber == 1)
        #expect(engine.totalIntervals == 4)
    }

    @Test("Start does nothing if already running")
    func startIgnoredWhileRunning() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        let profile = makeTestProfile()

        engine.start(profile: profile)
        time.advance(by: 3)
        engine.tick()

        // Try starting again
        let differentProfile = makeTestProfile(work: 99)
        engine.start(profile: differentProfile)

        // Should still be on original profile
        #expect(engine.currentState == .working(interval: 1))
        #expect(engine.totalIntervals == 4)
    }

    @Test("Tick decrements remaining seconds")
    func tickDecrements() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        engine.start(profile: makeTestProfile(work: 10))

        time.advance(by: 3)
        engine.tick()

        #expect(engine.remainingSeconds == 7)
    }
}

// MARK: - Full Cycle Progression

@Suite("TimerEngine Cycle Progression")
struct TimerEngineCycleTests {

    @Test("Standard 4-cycle: W1 → SB → W2 → SB → W3 → SB → W4 → LB → completed")
    func standardFourCycle() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        let delegate = MockTimerDelegate()
        engine.delegate = delegate

        let profile = makeTestProfile(work: 10, shortBreak: 5, longBreak: 8, cycles: 4)
        engine.start(profile: profile)

        // W1
        #expect(engine.currentState == .working(interval: 1))
        completeCurrentInterval(engine: engine, time: time, duration: 10)

        // SB1
        #expect(engine.currentState == .shortBreak)
        completeCurrentInterval(engine: engine, time: time, duration: 5)

        // W2
        #expect(engine.currentState == .working(interval: 2))
        completeCurrentInterval(engine: engine, time: time, duration: 10)

        // SB2
        #expect(engine.currentState == .shortBreak)
        completeCurrentInterval(engine: engine, time: time, duration: 5)

        // W3
        #expect(engine.currentState == .working(interval: 3))
        completeCurrentInterval(engine: engine, time: time, duration: 10)

        // SB3
        #expect(engine.currentState == .shortBreak)
        completeCurrentInterval(engine: engine, time: time, duration: 5)

        // W4
        #expect(engine.currentState == .working(interval: 4))
        completeCurrentInterval(engine: engine, time: time, duration: 10)

        // LB
        #expect(engine.currentState == .longBreak)
        completeCurrentInterval(engine: engine, time: time, duration: 8)

        // Completed
        #expect(engine.currentState == .completed)
        #expect(engine.elapsedWorkSeconds == 40) // 4 × 10
        #expect(delegate.completedFocusSeconds == 40)
    }

    @Test("Single cycle: W1 → LB → completed")
    func singleCycle() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        let delegate = MockTimerDelegate()
        engine.delegate = delegate

        let profile = makeTestProfile(work: 10, longBreak: 8, cycles: 1)
        engine.start(profile: profile)

        // W1
        #expect(engine.currentState == .working(interval: 1))
        completeCurrentInterval(engine: engine, time: time, duration: 10)

        // LB (no short break for single cycle)
        #expect(engine.currentState == .longBreak)
        completeCurrentInterval(engine: engine, time: time, duration: 8)

        #expect(engine.currentState == .completed)
        #expect(delegate.completedFocusSeconds == 10)
    }

    @Test("Two cycles: W1 → SB → W2 → LB → completed")
    func twoCycles() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)

        let profile = makeTestProfile(work: 10, shortBreak: 5, longBreak: 8, cycles: 2)
        engine.start(profile: profile)

        completeCurrentInterval(engine: engine, time: time, duration: 10) // W1
        #expect(engine.currentState == .shortBreak)
        completeCurrentInterval(engine: engine, time: time, duration: 5) // SB
        #expect(engine.currentState == .working(interval: 2))
        completeCurrentInterval(engine: engine, time: time, duration: 10) // W2
        #expect(engine.currentState == .longBreak)
        completeCurrentInterval(engine: engine, time: time, duration: 8) // LB

        #expect(engine.currentState == .completed)
        #expect(engine.elapsedWorkSeconds == 20)
    }
}

// MARK: - Delegate Callbacks

@Suite("TimerEngine Callbacks")
struct TimerEngineCallbackTests {

    @Test("All interval start/end callbacks fire in correct order")
    func callbackOrder() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        let delegate = MockTimerDelegate()
        engine.delegate = delegate

        let profile = makeTestProfile(work: 10, shortBreak: 5, longBreak: 8, cycles: 2)
        engine.start(profile: profile)

        completeCurrentInterval(engine: engine, time: time, duration: 10) // W1 ends
        completeCurrentInterval(engine: engine, time: time, duration: 5) // SB ends
        completeCurrentInterval(engine: engine, time: time, duration: 10) // W2 ends
        completeCurrentInterval(engine: engine, time: time, duration: 8) // LB ends

        let expectedStarts: [IntervalType] = [
            .work(number: 1), .shortBreak, .work(number: 2), .longBreak
        ]
        let expectedEnds: [IntervalType] = [
            .work(number: 1), .shortBreak, .work(number: 2), .longBreak
        ]

        #expect(delegate.startedIntervals == expectedStarts)
        #expect(delegate.endedIntervals == expectedEnds)
        #expect(delegate.completedFocusSeconds == 20)
    }
}

// MARK: - Stop

@Suite("TimerEngine Stop")
struct TimerEngineStopTests {

    @Test("Stop during work interval reports correct stats")
    func stopDuringWork() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        let delegate = MockTimerDelegate()
        engine.delegate = delegate

        let profile = makeTestProfile(work: 10, shortBreak: 5, cycles: 4)
        engine.start(profile: profile)

        // Complete W1 + SB1
        completeCurrentInterval(engine: engine, time: time, duration: 10)
        completeCurrentInterval(engine: engine, time: time, duration: 5)

        // Partially through W2
        time.advance(by: 7)
        engine.tick()
        engine.stop()

        #expect(engine.currentState == .idle)
        #expect(delegate.stoppedCompletedIntervals == 1) // Only W1 fully completed
        #expect(delegate.stoppedFocusSeconds == 17) // 10 (W1) + 7 (partial W2)
    }

    @Test("Stop during break interval")
    func stopDuringBreak() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        let delegate = MockTimerDelegate()
        engine.delegate = delegate

        let profile = makeTestProfile(work: 10, shortBreak: 5, cycles: 4)
        engine.start(profile: profile)

        completeCurrentInterval(engine: engine, time: time, duration: 10) // W1
        time.advance(by: 2) // Partial SB
        engine.tick()
        engine.stop()

        #expect(engine.currentState == .idle)
        #expect(delegate.stoppedCompletedIntervals == 1)
        #expect(delegate.stoppedFocusSeconds == 10) // Only W1, breaks don't count
    }

    @Test("Stop from idle does nothing")
    func stopFromIdle() {
        let engine = TimerEngine(timeProvider: MockTimeProvider())
        let delegate = MockTimerDelegate()
        engine.delegate = delegate

        engine.stop()

        #expect(delegate.stoppedCompletedIntervals == nil)
    }
}

// MARK: - Override

@Suite("TimerEngine Override")
struct TimerEngineOverrideTests {

    @Test("Override marks current interval as overridden")
    func overrideMarksInterval() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        engine.start(profile: makeTestProfile())

        #expect(engine.currentIntervalOverridden == false)
        engine.override()
        #expect(engine.currentIntervalOverridden == true)
    }

    @Test("Override resets on next work interval")
    func overrideResetsOnNextInterval() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        engine.start(profile: makeTestProfile(work: 10, shortBreak: 5, cycles: 2))

        engine.override()
        #expect(engine.currentIntervalOverridden == true)

        // Advance through W1 → SB → W2
        completeCurrentInterval(engine: engine, time: time, duration: 10)
        completeCurrentInterval(engine: engine, time: time, duration: 5)

        #expect(engine.currentState == .working(interval: 2))
        #expect(engine.currentIntervalOverridden == false)
    }

    @Test("Override during break does nothing")
    func overrideDuringBreak() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        engine.start(profile: makeTestProfile(work: 10, shortBreak: 5, cycles: 2))

        completeCurrentInterval(engine: engine, time: time, duration: 10) // W1

        #expect(engine.currentState == .shortBreak)
        engine.override()
        #expect(engine.currentIntervalOverridden == false)
    }
}

// MARK: - Background Reconciliation

@Suite("TimerEngine Reconciliation")
struct TimerEngineReconciliationTests {

    @Test("Reconcile adjusts remaining seconds after background")
    func reconcileAdjusts() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        engine.start(profile: makeTestProfile(work: 100))

        // Simulate 60 seconds passing in background
        time.advance(by: 60)
        engine.reconcile()

        #expect(engine.remainingSeconds == 40)
    }

    @Test("Reconcile completes interval if time exceeded")
    func reconcileCompletesInterval() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        let delegate = MockTimerDelegate()
        engine.delegate = delegate

        engine.start(profile: makeTestProfile(work: 10, shortBreak: 5, cycles: 1))

        // Simulate more time passing than the work interval
        time.advance(by: 15)
        engine.reconcile()

        // Should have advanced past the work interval
        #expect(engine.currentState != .working(interval: 1))
    }

    @Test("Reconcile does nothing in idle state")
    func reconcileIdleNoop() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)

        engine.reconcile() // Should not crash
        #expect(engine.currentState == .idle)
    }
}
