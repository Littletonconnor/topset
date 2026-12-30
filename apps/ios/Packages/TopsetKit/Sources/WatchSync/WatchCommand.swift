import Foundation
import Training

/// One thing the lifter did on the Watch. Each says how things stand
/// afterwards ("this set is logged at 225 × 5"), never a step to repeat, so
/// taking one twice changes nothing.
public struct WatchCommand: Codable, Hashable, Sendable {
    /// How a set stands. `loggedAt` nil: not logged.
    public struct Result: Codable, Hashable, Sendable {
        public var setID: String
        /// Its lift, so a set done while the phone took its row away is still kept.
        public var liftID: String
        /// What the lift is, so a set done after the phone took the whole lift away is still kept.
        public var exerciseID: String?
        public var figure: SetInput
        public var loggedAt: Date?

        public init(setID: String, liftID: String, exerciseID: String? = nil, figure: SetInput, loggedAt: Date?) {
            self.setID = setID
            self.liftID = liftID
            self.exerciseID = exerciseID
            self.figure = figure
            self.loggedAt = loggedAt
        }
    }

    /// What went wrong on the Watch, for the phone to report: it has no crash reporting of its own.
    public enum Trouble: String, Codable, Sendable {
        case startHealth = "start_health"
        case saveHealth = "save_health"
    }

    public enum Action: Codable, Hashable, Sendable {
        case set(Result)
        /// One more set of a lift, with the id the Watch gave it.
        case addSet(liftID: String, setID: String)
        /// The lift's sets still to do go.
        case skip(liftID: String)
        /// A rest of `seconds` that ends at `endsAt`; nil ends the rest.
        case rest(endsAt: Date?, seconds: Int)
        case finish
        /// The Watch started measuring heart rate and calories, and will save them to Apple Health.
        case recording
        /// The Watch's workout is in Apple Health under this id; nil when Health didn't take it.
        case saved(healthID: UUID?)
        case trouble(Trouble)
    }

    /// Counts up from 1 on each Watch, so the phone takes each command once.
    public var number: Int
    public var workoutID: String
    public var madeAt: Date
    public var action: Action

    public init(number: Int, workoutID: String, madeAt: Date, action: Action) {
        self.number = number
        self.workoutID = workoutID
        self.madeAt = madeAt
        self.action = action
    }
}

/// What the Watch sends: every command the phone hasn't said it has, oldest
/// first. A batch lost on the way is covered whole by the next.
public struct WatchBatch: Codable, Hashable, Sendable {
    /// Which Watch: each one counts its own commands.
    public var watch: String
    public var commands: [WatchCommand]
    /// When Start was tapped, for the phone to start today's workout. Nil otherwise.
    public var startedAt: Date?

    public init(watch: String, commands: [WatchCommand], startedAt: Date? = nil) {
        self.watch = watch
        self.commands = commands
        self.startedAt = startedAt
    }

    /// The commands after `number`, in order: what a phone that has the rest still needs.
    public func commands(after number: Int) -> [WatchCommand] {
        commands.filter { $0.number > number }.sorted { $0.number < $1.number }
    }

    /// True when Start was tapped just now. One delivered long after is an old wish.
    public func asksToStart(now: Date) -> Bool {
        startedAt.map { abs(now.timeIntervalSince($0)) < 60 } ?? false
    }
}
