import Contracts
import Training

/// Everything a review screen shows about going from one plan to another:
/// the changes by day with what each exercise was and becomes, the plan-level
/// changes, weekly sets before and after, the muscles that move, and what is
/// worth a look. The same shape serves your own edits, an AI's change, an AI's
/// new program, and the change log's version detail.
public struct PlanReview: Sendable {
    public struct Change: Hashable, Sendable, Identifiable {
        public enum Kind: Hashable, Sendable {
            case added
            case removed
            /// Same exercise, new sets, reps, load, RPE or rest.
            case changed
            /// Another exercise in the same slot.
            case swapped
        }

        /// Who made a change, when a draft was edited before accepting.
        public enum Author: Hashable, Sendable {
            case drafter
            case you
        }

        public let kind: Kind
        public let slotKey: String
        public let exerciseID: String
        /// For a swap, the exercise it replaces.
        public let replacedExerciseID: String?
        /// "4 × 4–6 · 235 lb"; nil for an addition.
        public let before: String?
        /// "5 × 3–5 · 245 lb"; for a removal, what it was.
        public let after: String
        public let author: Author?
        public var id: String { slotKey }
    }

    public struct Day: Hashable, Sendable, Identifiable {
        public let dayKey: String
        /// "Monday · Squat", or "Squat" without a weekday.
        public let title: String
        public let changes: [Change]
        /// Exercises on the day that did not change.
        public let unchanged: Int
        public let isNew: Bool
        public let isRemoved: Bool
        public var id: String { dayKey }
    }

    /// A change to the whole program: "Length 8 weeks → 6 weeks".
    public struct Line: Hashable, Sendable, Identifiable {
        public let label: String
        public let before: String
        public let after: String
        /// The change as a review's title: "Make it 6 weeks".
        public let headline: String
        public var id: String { label }
    }

    public struct Volume: Hashable, Sendable, Identifiable {
        public let group: MuscleGroup
        public let before: Double
        public let after: Double
        public var id: MuscleGroup { group }
        /// "Back".
        public var name: String { PlanReview.name(group) }
        /// The weekly sets most lifters grow on for this group.
        public var range: ClosedRange<Double> { PlanVolume.range(for: group) }
    }

    public struct Warning: Hashable, Sendable, Identifiable {
        public let title: String
        public let detail: String
        public var id: String { title }
    }

    public let days: [Day]
    public let program: [Line]
    /// Muscles whose weekly sets moved, in the summary's order. A brand-new
    /// program lists every muscle, a missed one at 0, so a gap shows.
    public let volume: [Volume]
    public let warnings: [Warning]
    public let setsBefore: Int
    public let setsAfter: Int
    public let exercisesBefore: Int
    public let exercisesAfter: Int

    /// - Parameters:
    ///   - old: the plan as it is now; nil for a brand-new program.
    ///   - drafted: an AI's draft that `new` edited, to tell its changes from yours.
    public init(
        from old: ProgramSpec?,
        to new: ProgramSpec,
        drafted: ProgramSpec? = nil,
        exercise: (String) -> ExerciseInput?
    ) {
        let before = old ?? ProgramSpec(name: new.name, goal: new.goal, weeks: new.weeks, days: [])
        days = Self.days(from: before, to: new, drafted: drafted)
        program = old.map { Self.lines(from: $0, to: new) } ?? []
        let volumeBefore = Dictionary(
            PlanVolume.weekly(before.days, exercise: exercise).map { ($0.group, $0.sets) }, uniquingKeysWith: +)
        let volumeAfter = Dictionary(
            PlanVolume.weekly(new.days, exercise: exercise).map { ($0.group, $0.sets) }, uniquingKeysWith: +)
        let everyGroup = old == nil && volumeAfter.values.contains { $0 > 0 }
        volume = MuscleGroup.allCases.compactMap { group in
            let was = volumeBefore[group] ?? 0
            let now = volumeAfter[group] ?? 0
            return was == now && !everyGroup ? nil : Volume(group: group, before: was, after: now)
        }
        warnings = old == nil ? [] : Self.warnings(volume)
        setsBefore = before.days.reduce(0) { $0 + PlanText.sets(in: $1) }
        setsAfter = new.days.reduce(0) { $0 + PlanText.sets(in: $1) }
        exercisesBefore = before.days.reduce(0) { $0 + $1.prescriptions.count }
        exercisesAfter = new.days.reduce(0) { $0 + $1.prescriptions.count }
    }

    /// How many things change: each exercise, day and program-level line.
    public var changeCount: Int {
        program.count + days.reduce(0) { $0 + ($1.isNew || $1.isRemoved ? 1 : $1.changes.count) }
    }

    public var isEmpty: Bool { changeCount == 0 }

    /// Muscles over their range before and after, which no warning names.
    public func alreadyOver() -> [Volume] {
        volume.filter {
            let high = $0.range.upperBound
            return $0.before > high && $0.after > high && $0.after <= $0.before
        }
    }

    /// "Back" from `.back`.
    public static func name(_ group: MuscleGroup) -> String {
        group.rawValue.prefix(1).uppercased() + group.rawValue.dropFirst()
    }
}
