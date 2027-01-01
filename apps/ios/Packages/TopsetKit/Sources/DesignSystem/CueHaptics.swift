import CoreHaptics
import Dispatch

/// Topset's own haptic patterns, on a queue of their own: starting the haptic engine waits on another process for an
/// answer, which has taken a second on a phone, and the main thread never waits with it.
actor CueHaptics {
    /// What plays a pattern: Core Haptics' engine, or a stand-in in tests.
    nonisolated protocol Engine {
        /// Returns once the engine runs; at once when it already does.
        func start() throws
        func play(_ pattern: CHHapticPattern) throws
    }

    private nonisolated let queue = DispatchSerialQueue(label: "app.topset.haptics", qos: .userInteractive)
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    private let make: @Sendable () throws -> any Engine
    private var engine: (any Engine)?

    init(make: @escaping @Sendable () throws -> any Engine = { try PhoneEngine() }) {
        self.make = make
    }

    /// Plays a pattern now. An engine that fails is dropped, so the next cue makes a fresh one.
    func play(_ pattern: CuePattern) throws {
        do {
            let engine = try self.engine ?? make()
            self.engine = engine
            try engine.start()
            try engine.play(pattern.pattern())
        } catch {
            engine = nil
            throw error
        }
    }
}
