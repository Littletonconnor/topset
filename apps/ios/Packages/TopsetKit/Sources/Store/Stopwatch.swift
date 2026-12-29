import Foundation

/// How long, in milliseconds, what the lifter waits for may hold the main
/// thread before it is raised as slow. Each repeats a limit in
/// `perf-budgets.json`; `pnpm check:repo` fails when the two differ.
public enum Budget {
    /// Log a set, the write and the screen's change included.
    public static let logSet = 50.0
    /// Start a workout, or open the one still running.
    public static let openWorkout = 150.0
    /// Open the app: from its first line of code to Today with its answers on it.
    public static let launch = 600.0
    /// What only the server can answer while the lifter looks at a loader: signing in, or a friend's link.
    public static let answer = 3000.0
    /// Anything else: the length at which a wait is felt as a hang.
    public static let hang = 250.0
}

/// How long something held the lifter up, against what it may take.
public struct Wait: Sendable {
    public let ms: Double
    public let budget: Double
    /// What the time went into, in milliseconds, by a name from the code.
    public let steps: KeyValuePairs<StaticString, Double>
    /// The part iOS took with Topset idle, in milliseconds. The budget holds the rest: no code here makes it shorter.
    public let system: Double

    public init(
        ms: Double, budget: Double, steps: KeyValuePairs<StaticString, Double> = [:], system: Double = 0
    ) {
        self.ms = ms
        self.system = system
        self.budget = budget
        self.steps = steps
    }

    public init(_ duration: Duration, budget: Double) {
        self.init(ms: Stopwatch.milliseconds(duration), budget: budget)
    }
}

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

    /// The time since the start, against `budget` milliseconds.
    public func wait(budget: Double, steps: KeyValuePairs<StaticString, Double> = [:]) -> Wait {
        Wait(ms: total, budget: budget, steps: steps)
    }

    static func milliseconds(_ duration: Duration) -> Double {
        let (seconds, attoseconds) = duration.components
        return Double(seconds) * 1000 + Double(attoseconds) / 1e15
    }
}
