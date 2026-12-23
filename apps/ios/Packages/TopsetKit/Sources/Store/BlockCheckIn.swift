import Contracts
import Foundation

/// The check-in at the end of a block: in the program's last week, what the
/// next block will change and why, each change with its own switch. Loads and
/// reps keep moving on their own every session; only changes to the program
/// itself wait here. Answered or not, the next block starts the day after this
/// one ends: unanswered, it runs the same plan.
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

        /// True for a change to sets a week; false for one to a lift.
        public var isSets: Bool {
            if case .sets = kind { true } else { false }
        }

        /// "Chest", "Leg press", "Incline dumbbell press".
        public var title: String {
            switch kind {
            case .sets(let group, _, _): group
            case .reps(let exercise, _, _): exercise
            case .swap(let from, let to): to ?? from
            }
        }

        /// "12 → 14", "10–15 → 6–10 reps"; nil for a swap.
        public var value: String? {
            switch kind {
            case .sets(_, let from, let to): "\(from) → \(to)"
            case .reps(_, let from?, let to): "\(Self.range(from)) → \(Self.range(to)) reps"
            case .reps(_, nil, let to): "\(Self.range(to)) reps"
            case .swap: nil
            }
        }

        private static func range(_ range: WireRange) -> String {
            range.min == range.max ? "\(Int(range.min))" : "\(Int(range.min))–\(Int(range.max))"
        }
    }

    public var programID: String
    /// The block ending now, counting the program's earlier runs under the same name.
    public var block: Int
    /// Weeks the next block runs.
    public var weeks: Int
    /// "Build", "Heavy", "Test"; nil when no purpose was worked out.
    public var purpose: String?
    /// True when the last week of the next block is a lighter one.
    public var lighterLastWeek: Bool
    /// The last day of this block.
    public var endsOn: Date
    /// The next block's first day: the day after this one ends.
    public var startsOn: Date
    public var changes: [Change]
    /// Muscle groups whose sets stay as they are.
    public var kept: [String]
    /// The next block's length and deload when they differ from this one's, as a test week does. No switch.
    public var weekEdits: [ChangeOp] = []

    public init(
        programID: String, block: Int, weeks: Int, purpose: String? = nil, lighterLastWeek: Bool, endsOn: Date,
        startsOn: Date, changes: [Change] = [], kept: [String] = []
    ) {
        self.programID = programID
        self.block = block
        self.weeks = weeks
        self.purpose = purpose
        self.lighterLastWeek = lighterLastWeek
        self.endsOn = endsOn
        self.startsOn = startsOn
        self.changes = changes
        self.kept = kept
    }

    /// The block that starts next.
    public var next: Int { block + 1 }

    /// "Your next block is ready".
    public var headline: String { String(localized: "Your next block is ready") }

    /// "Block 2 ends Sunday. 3 changes for block 3, based on how each lift progressed."
    public func detail(now: Date = .now, calendar: Calendar = .current) -> String {
        let ends = Self.when(endsOn, now: now, calendar: calendar)
        let ready = changes.filter(\.isReady).count
        switch ready {
        case 0:
            return String(
                localized:
                    "Block \(block) ends \(ends). Every muscle is progressing, so block \(next) keeps the same sets and lifts."
            )
        case 1:
            return String(
                localized: "Block \(block) ends \(ends). 1 change for block \(next), based on how each lift progressed."
            )
        default:
            return String(
                localized:
                    "Block \(block) ends \(ends). \(ready) changes for block \(next), based on how each lift progressed."
            )
        }
    }

    /// "Build · 5 weeks · deload in week 5", "6 weeks".
    public var summary: String {
        var parts: [String] = []
        if let purpose { parts.append(purpose) }
        parts.append(weeks == 1 ? String(localized: "1 week") : String(localized: "\(weeks) weeks"))
        if lighterLastWeek { parts.append(String(localized: "deload in week \(weeks)")) }
        return parts.joined(separator: " · ")
    }

    /// "Back and quads keep their sets."; nil with nothing kept.
    public var keptLine: String? {
        guard let first = kept.first else { return nil }
        let rest = kept.dropFirst().map { $0.lowercased() }
        let names =
            rest.isEmpty ? first : ([first] + rest.dropLast()).joined(separator: ", ") + " and " + (rest.last ?? "")
        return kept.count == 1
            ? String(localized: "\(names) keeps its sets.") : String(localized: "\(names) keep their sets.")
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
