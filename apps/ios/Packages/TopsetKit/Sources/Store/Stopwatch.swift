import Foundation

/// Times the steps of one stretch of work, such as a launch, for a note:
/// each `lap()` is the milliseconds since the one before. Sentry's hang
/// reports carry no culprit when the main thread is idle by the time they
/// look, so the slow step has to name itself in the notes around them.
public struct Stopwatch: Sendable {
    private let began: ContinuousClock.Instant
    private var last: ContinuousClock.Instant

    public init() {
        began = .now
        last = began
    }

    /// Milliseconds since the last lap, or since the start for the first, and starts the next lap.
    public mutating func lap() -> Double {
        let now = ContinuousClock.Instant.now
        defer { last = now }
        return Self.milliseconds(now - last)
    }

    /// Milliseconds since the start.
    public var total: Double {
        Self.milliseconds(ContinuousClock.Instant.now - began)
    }

    static func milliseconds(_ duration: Duration) -> Double {
        let (seconds, attoseconds) = duration.components
        return Double(seconds) * 1000 + Double(attoseconds) / 1e15
    }
}
