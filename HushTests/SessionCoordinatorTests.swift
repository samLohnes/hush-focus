import Testing
import Foundation
import SwiftData

// MARK: - Mock BlockingManager

final class MockBlockingManager: BlockingManaging {
    var isAuthorized: Bool = true
    var shieldsApplied: Bool = false
    var schedulesRegistered: Bool = false
    var applyShieldsCallCount: Int = 0
    var removeShieldsCallCount: Int = 0

    func requestAuthorization() async -> Bool { isAuthorized }

    func applyShields(for profile: TimerProfile) {
        shieldsApplied = true
        applyShieldsCallCount += 1
    }

    func removeAllShields() {
        shieldsApplied = false
        removeShieldsCallCount += 1
    }

    func registerSchedules(for profile: TimerProfile, startingAt start: Date) {
        schedulesRegistered = true
    }

    func unregisterAllSchedules() {
        schedulesRegistered = false
    }
}

// MARK: - Mock FocusManager

final class MockFocusManager: FocusManaging {
    var isSetUp: Bool = true
    var focusActive: Bool = false

    func activateFocus() {
        guard isSetUp else { return }
        focusActive = true
    }

    func deactivateFocus() {
        guard isSetUp else { return }
        focusActive = false
    }
}

// MARK: - Test Helpers

private func makeTestContainer() throws -> ModelContainer {
    let schema = Schema([
        TimerProfile.self, FocusSession.self, OverrideEvent.self, UserSettings.self,
    ])
    let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
    return try ModelContainer(for: schema, configurations: [config])
}

private func makeTestProfile(
    work: Int = 10, shortBreak: Int = 5, longBreak: Int = 8, cycles: Int = 2
) -> TimerProfile {
    TimerProfile(
        name: "Test",
        workDurationSeconds: work,
        shortBreakDurationSeconds: shortBreak,
        longBreakDurationSeconds: longBreak,
        cyclesBeforeLongBreak: cycles
    )
}

private func makeCoordinator(
    time: MockTimeProvider = MockTimeProvider(),
    blocking: MockBlockingManager = MockBlockingManager(),
    focus: MockFocusManager = MockFocusManager(),
    container: ModelContainer? = nil
) throws -> (SessionCoordinator, MockTimeProvider, MockBlockingManager, MockFocusManager) {
    let c = try container ?? makeTestContainer()
    let engine = TimerEngine(timeProvider: time)
    let dm = DataManager(modelContainer: c)
    let coordinator = SessionCoordinator(
        engine: engine,
        blockingManager: blocking,
        focusManager: focus,
        dataManager: dm,
        defaults: UserDefaults.standard
    )
    return (coordinator, time, blocking, focus)
}

// MARK: - Session Lifecycle

@Suite("SessionCoordinator Lifecycle")
struct SessionCoordinatorLifecycleTests {

    @Test("Start activates shields, focus, and timer")
    func startActivatesAll() async throws {
        let (coord, _, blocking, focus) = try makeCoordinator()
        let profile = makeTestProfile()

        await coord.start(profile: profile)

        #expect(coord.isSessionActive == true)
        #expect(coord.currentTimerState == .working(interval: 1))
        #expect(blocking.shieldsApplied == true)
        #expect(blocking.schedulesRegistered == true)
        #expect(focus.focusActive == true)
    }

    @Test("Start skips shields when not authorized")
    func startSkipsShieldsWhenUnauthorized() async throws {
        let blocking = MockBlockingManager()
        blocking.isAuthorized = false
        let (coord, _, _, _) = try makeCoordinator(blocking: blocking)

        await coord.start(profile: makeTestProfile())

        #expect(coord.isSessionActive == true)
        #expect(blocking.shieldsApplied == false)
        #expect(blocking.schedulesRegistered == false)
    }

    @Test("Start skips focus when not set up")
    func startSkipsFocusWhenNotSetUp() async throws {
        let focus = MockFocusManager()
        focus.isSetUp = false
        let (coord, _, _, _) = try makeCoordinator(focus: focus)

        await coord.start(profile: makeTestProfile())

        #expect(focus.focusActive == false)
    }

    @Test("Stop cleans up everything")
    func stopCleansUp() async throws {
        let (coord, _, blocking, focus) = try makeCoordinator()

        await coord.start(profile: makeTestProfile())
        await coord.stop()

        #expect(coord.isSessionActive == false)
        #expect(blocking.shieldsApplied == false)
        #expect(blocking.schedulesRegistered == false)
        #expect(focus.focusActive == false)
    }

    @Test("Double start is ignored")
    func doubleStartIgnored() async throws {
        let (coord, _, blocking, _) = try makeCoordinator()

        await coord.start(profile: makeTestProfile())
        let firstCallCount = blocking.applyShieldsCallCount
        await coord.start(profile: makeTestProfile(work: 99))

        #expect(blocking.applyShieldsCallCount == firstCallCount)
    }
}

// MARK: - Interval Transitions

@Suite("SessionCoordinator Interval Transitions")
struct SessionCoordinatorTransitionTests {

    @Test("Work → break removes shields")
    func workToBreakRemovesShields() async throws {
        let (coord, time, blocking, _) = try makeCoordinator()
        let profile = makeTestProfile(work: 10, shortBreak: 5, cycles: 2)

        await coord.start(profile: profile)
        #expect(blocking.shieldsApplied == true)

        // Complete W1
        time.advance(by: 10)
        coord.engine.tick()

        // Now in short break — shields should be removed
        #expect(coord.currentTimerState == .shortBreak)
        #expect(blocking.shieldsApplied == false)
    }

    @Test("Break → work re-applies shields")
    func breakToWorkReappliesShields() async throws {
        let (coord, time, blocking, _) = try makeCoordinator()
        let profile = makeTestProfile(work: 10, shortBreak: 5, cycles: 2)

        await coord.start(profile: profile)

        // W1 → SB
        time.advance(by: 10)
        coord.engine.tick()
        #expect(blocking.shieldsApplied == false)

        // SB → W2
        time.advance(by: 5)
        coord.engine.tick()
        #expect(coord.currentTimerState == .working(interval: 2))
        #expect(blocking.shieldsApplied == true)
    }

    @Test("Interval label updates correctly")
    func intervalLabelUpdates() async throws {
        let (coord, time, _, _) = try makeCoordinator()
        let profile = makeTestProfile(work: 10, shortBreak: 5, longBreak: 8, cycles: 2)

        await coord.start(profile: profile)
        #expect(coord.currentIntervalLabel == "Work 1 of 2")

        time.advance(by: 10)
        coord.engine.tick()
        #expect(coord.currentIntervalLabel == "Short Break")

        time.advance(by: 5)
        coord.engine.tick()
        #expect(coord.currentIntervalLabel == "Work 2 of 2")

        time.advance(by: 10)
        coord.engine.tick()
        #expect(coord.currentIntervalLabel == "Long Break")
    }

    @Test("Session completion cleans up")
    func sessionCompletionCleansUp() async throws {
        let (coord, time, blocking, focus) = try makeCoordinator()
        let profile = makeTestProfile(work: 10, shortBreak: 5, longBreak: 8, cycles: 1)

        await coord.start(profile: profile)

        // W1 → LB → completed
        time.advance(by: 10)
        coord.engine.tick()
        time.advance(by: 8)
        coord.engine.tick()

        #expect(coord.currentTimerState == .completed)
        #expect(coord.isSessionActive == false)
        #expect(blocking.shieldsApplied == false)
        #expect(focus.focusActive == false)
    }
}

// MARK: - Override Flow

@Suite("SessionCoordinator Override Flow")
struct SessionCoordinatorOverrideTests {

    @Test("Begin override sets countdown state")
    func beginOverrideSetsState() async throws {
        let (coord, _, _, _) = try makeCoordinator()

        await coord.start(profile: makeTestProfile())
        coord.beginOverrideFlow()

        #expect(coord.isOverrideInProgress == true)
        #expect(coord.isOverrideCountdownActive == true)
        #expect(coord.overrideCountdownRemaining == 15)
    }

    @Test("Cancel override resets all state")
    func cancelOverrideResets() async throws {
        let (coord, _, _, _) = try makeCoordinator()

        await coord.start(profile: makeTestProfile())
        coord.beginOverrideFlow()
        coord.cancelOverride()

        #expect(coord.isOverrideInProgress == false)
        #expect(coord.isOverrideCountdownActive == false)
        #expect(coord.overrideCountdownRemaining == 0)
    }

    @Test("Confirm override removes shields and logs event")
    func confirmOverrideRemovesShields() async throws {
        let (coord, _, blocking, _) = try makeCoordinator()

        await coord.start(profile: makeTestProfile())
        #expect(blocking.shieldsApplied == true)

        coord.beginOverrideFlow()
        await coord.confirmOverride()

        #expect(blocking.shieldsApplied == false)
        #expect(coord.isOverrideInProgress == false)
    }

    @Test("Reset countdown keeps override in progress")
    func resetCountdownKeepsInProgress() async throws {
        let (coord, _, _, _) = try makeCoordinator()

        await coord.start(profile: makeTestProfile())
        coord.beginOverrideFlow()
        coord.resetOverrideCountdown()

        #expect(coord.isOverrideInProgress == true)
        #expect(coord.isOverrideCountdownActive == false)
        #expect(coord.overrideCountdownRemaining == 0)
    }

    @Test("Override ignored when not in work interval")
    func overrideIgnoredDuringBreak() async throws {
        let (coord, time, _, _) = try makeCoordinator()

        await coord.start(profile: makeTestProfile(work: 10, shortBreak: 5, cycles: 2))
        time.advance(by: 10)
        coord.engine.tick()
        // Now in short break

        coord.beginOverrideFlow()
        #expect(coord.isOverrideInProgress == false)
    }

    @Test("Override ignored when no session active")
    func overrideIgnoredWhenIdle() throws {
        let (coord, _, _, _) = try makeCoordinator()

        coord.beginOverrideFlow()
        #expect(coord.isOverrideInProgress == false)
    }
}
