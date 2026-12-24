import Contracts
import Foundation

/// What running a program again changes: offered in its last week, each change
/// with its reason and its own switch. Loads and reps keep moving on their own
/// every session; only changes to the program itself wait here. Answered or
/// not, the program starts again the day after it ends: unanswered, with no
/// changes.
public struct BlockCheckIn: Hashable, Sendable {
    /// One change to the program, with its reason and the edits that make it.
    public struct Change: Hashable, Sendable, Identifiable {
        public enum Kind: Hashable, Sendable {
            /// Weekly hard sets for a muscle group: "Chest", 12 → 14.
            case sets(group: String, from: Int, to: Int)
            /// A lift's rep range: "Leg press", 10–15 → 6–10; `from` nil for a lift with no range before.
            case reps(exercise: String, from: WireRange?, to: WireRange)
            /// A lift replaced; `to` nil until a lift is picked.
            case swap(from: String, to: String?)
        }

        /// Stable for the switch: "sets:chest", "rep_range:legs-a.2", "swap:push-a.3".
        public var id: String
        public var kind: Kind
        /// One plain sentence, at most 140 characters.
        public var reason: String
        /// The edits that make the change on the next block's plan; empty while a swap has no lift picked.
        public var edits: [ChangeOp]

        public init(id: String, kind: Kind, reason: String, edits: [ChangeOp]) {
            self.id = id
            self.kind = kind
            self.reason = reason
            self.edits = edits
        }

        /// False for a swap with no lift picked yet: it can't be switched on.
        public var isReady: Bool { !edits.isEmpty }

        /// "Chest: 12 → 14 sets a week", "Leg press: 10–15 → 6–10 reps", "Incline dumbbell press for Incline bench press".
        public var line: String {
            switch kind {
            case .sets(let group, let from, let to): String(localized: "\(group): \(from) → \(to) sets a week")
            case .reps(let lift, let from?, let to):
                String(localized: "\(lift): \(Self.range(from)) → \(Self.range(to)) reps")
            case .reps(let lift, nil, let to): String(localized: "\(lift): \(Self.range(to)) reps")
            case .swap(let from, let to?): String(localized: "\(to) for \(from)")
            case .swap(let from, nil): from
            }
        }

        private static func range(_ range: WireRange) -> String {
            range.min == range.max ? "\(Int(range.min))" : "\(Int(range.min))–\(Int(range.max))"
        }
    }

    public var programID: String
    public var programName: String
    /// Weeks it runs next time.
    public var weeks: Int
    /// The next run is a week of testing maxes.
    public var isTest: Bool
    /// The last day of this run.
    public var endsOn: Date
    /// The first day of the next one: the day after.
    public var startsOn: Date
    public var changes: [Change]
    /// The next run's length and deload when they differ from this one's, as a test week does. No switch.
    public var weekEdits: [ChangeOp] = []

    public init(
        programID: String, programName: String, weeks: Int, isTest: Bool = false, endsOn: Date, startsOn: Date,
        changes: [Change] = []
    ) {
        self.programID = programID
        self.programName = programName
        self.weeks = weeks
        self.isTest = isTest
        self.endsOn = endsOn
        self.startsOn = startsOn
        self.changes = changes
    }

    /// "Sunday" for a last day in the week ahead, "today", or "Dec 21" further out.
    public func endsText(now: Date = .now, calendar: Calendar = .current) -> String {
        Self.when(endsOn, now: now, calendar: calendar)
    }

    /// The next block's plan: this one's at the next block's length, with every ready change
    /// not switched off applied, from week 1. A change whose edits no longer fit the plan is left out.
    public func plan(from current: ProgramSpec, off: Set<String>) -> ProgramSpec {
        var plan = Diagnostics.attempt { try current.applying(weekEdits) } ?? current
        for change in changes where change.isReady && !off.contains(change.id) {
            if let next = Diagnostics.attempt({ try plan.applying(change.edits) }) { plan = next }
        }
        plan.startOn = nil
        return plan
    }

    /// "Sunday" within the week ahead, "today", or "Dec 21" further out.
    static func when(_ date: Date, now: Date, calendar: Calendar) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return String(localized: "today") }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: date).day ?? 0
        return days > 0 && days < 7
            ? date.formatted(.dateTime.weekday(.wide)) : date.formatted(.dateTime.month(.abbreviated).day())
    }
}
