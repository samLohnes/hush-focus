import Testing
import Foundation

@Suite("IntervalQueue Index Mapping")
struct IntervalQueueIndexTests {

    // The queue layout for N cycles is:
    // [W1, SB, W2, SB, ..., W(N), LB]
    // Index:  0   1   2   3       2(N-1)  2(N-1)+1

    @Test("Working interval 1 maps to index 0")
    func workInterval1() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        engine.start(profile: makeProfile(cycles: 4))

        #expect(engine.currentState == .working(interval: 1))
        // W1 = index 0
        let index = queueIndex(for: engine, cycles: 4)
        #expect(index == 0)
    }

    @Test("Short break after W1 maps to index 1")
    func shortBreakAfterW1() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        engine.start(profile: makeProfile(work: 10, cycles: 4))

        time.advance(by: 10)
        engine.tick()

        #expect(engine.currentState == .shortBreak)
        let index = queueIndex(for: engine, cycles: 4)
        #expect(index == 1)
    }

    @Test("Working interval 2 maps to index 2")
    func workInterval2() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        engine.start(profile: makeProfile(work: 10, shortBreak: 5, cycles: 4))

        time.advance(by: 10); engine.tick() // W1 → SB
        time.advance(by: 5); engine.tick()  // SB → W2

        #expect(engine.currentState == .working(interval: 2))
        let index = queueIndex(for: engine, cycles: 4)
        #expect(index == 2)
    }

    @Test("Long break maps to last index")
    func longBreak() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        engine.start(profile: makeProfile(work: 10, shortBreak: 5, cycles: 2))

        time.advance(by: 10); engine.tick() // W1 → SB
        time.advance(by: 5); engine.tick()  // SB → W2
        time.advance(by: 10); engine.tick() // W2 → LB

        #expect(engine.currentState == .longBreak)
        let index = queueIndex(for: engine, cycles: 2)
        // 2 cycles: [W1, SB, W2, LB] → LB = index 3 = (2-1)*2+1
        #expect(index == 3)
    }

    @Test("Idle returns nil")
    func idle() {
        let engine = TimerEngine(timeProvider: MockTimeProvider())
        let index = queueIndex(for: engine, cycles: 4)
        #expect(index == nil)
    }

    @Test("Completed returns nil")
    func completed() {
        let time = MockTimeProvider()
        let engine = TimerEngine(timeProvider: time)
        engine.start(profile: makeProfile(work: 10, shortBreak: 5, longBreak: 5, cycles: 1))

        time.advance(by: 10); engine.tick() // W1 → LB
        time.advance(by: 5); engine.tick()  // LB → completed

        #expect(engine.currentState == .completed)
        let index = queueIndex(for: engine, cycles: 1)
        #expect(index == nil)
    }

    // MARK: - Helpers

    /// Mirrors the queueIndex logic from TimerView.
    private func queueIndex(for engine: TimerEngine, cycles: Int) -> Int? {
        switch engine.currentState {
        case .idle, .completed:
            return nil
        case .working(let interval):
            return (interval - 1) * 2
        case .shortBreak:
            return (engine.currentIntervalNumber - 1) * 2 + 1
        case .longBreak:
            return (cycles - 1) * 2 + 1
        }
    }

    private func makeProfile(
        work: Int = 10, shortBreak: Int = 5, longBreak: Int = 8, cycles: Int = 4
    ) -> TimerProfile {
        TimerProfile(
            name: "Test",
            workDurationSeconds: work,
            shortBreakDurationSeconds: shortBreak,
            longBreakDurationSeconds: longBreak,
            cyclesBeforeLongBreak: cycles
        )
    }
}
