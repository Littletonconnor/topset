import CoreHaptics
import Foundation
import Synchronization
import Testing

@testable import DesignSystem

@Suite("Cue haptics")
struct CueHapticsTests {
    /// What the engines did, and whether the main thread kept moving meanwhile.
    private nonisolated final class Log: Sendable {
        struct Entries {
            var engines = 0
            var starts = 0
            var patterns = 0
            var mainMoved = false
        }

        private let entries = Mutex(Entries())

        var now: Entries { entries.withLock { $0 } }

        @discardableResult
        func note<Value: Sendable>(_ change: @Sendable (inout Entries) -> Value) -> Value {
            entries.withLock { change(&$0) }
        }
    }

    private nonisolated struct Busy: Error {}

    private nonisolated struct StandIn: CueHaptics.Engine {
        let log: Log
        var isBusy = false
        /// Waits for the main thread to move, as the phone's engine waits for another process.
        var waits = false

        func start() throws {
            log.note { $0.starts += 1 }
            if isBusy { throw Busy() }
            for _ in 0..<2000 where waits && !log.now.mainMoved { usleep(1000) }
        }
        func play(_ pattern: CHHapticPattern) throws { log.note { $0.patterns += 1 } }
    }

    @Test("the main thread moves on while the engine starts, which has taken a second on a phone")
    func mainMovesOn() async throws {
        let log = Log()
        let haptics = CueHaptics { StandIn(log: log, waits: true) }
        let cue = Task { try await haptics.play(.restOver) }
        while log.now.starts == 0 { await Task.yield() }
        #expect(log.now.patterns == 0, "The engine is still starting, and the main thread is already here")
        log.note { $0.mainMoved = true }
        try await cue.value
        #expect(log.now.patterns == 1)
    }

    @Test("one engine plays every cue")
    func kept() async throws {
        let log = Log()
        let haptics = CueHaptics {
            log.note { $0.engines += 1 }
            return StandIn(log: log)
        }
        try await haptics.play(.restOver)
        try await haptics.play(.newBest)
        #expect(log.now.engines == 1)
        #expect(log.now.patterns == 2)
    }

    @Test("an engine that can't start is dropped, and the next cue plays on a new one")
    func busy() async throws {
        let log = Log()
        let haptics = CueHaptics {
            StandIn(
                log: log,
                isBusy: log.note {
                    $0.engines += 1
                    return $0.engines == 1
                })
        }
        await #expect(throws: Busy.self) { try await haptics.play(.restOver) }
        try await haptics.play(.restOver)
        #expect(log.now.engines == 2)
        #expect(log.now.patterns == 1)
    }
}
