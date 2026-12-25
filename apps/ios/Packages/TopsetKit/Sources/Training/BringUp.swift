/// Six weeks that put one or two muscles first. They get more sets and open
/// their workouts, while other muscles give up a set for each one added on the
/// day, so a workout takes about as long as before. A muscle keeps its size on
/// far fewer sets than it took to build, so the ones that give stay in the range
/// they grow on, or above half of what they had.
public struct BringUp: Hashable, Sendable {
    public struct Lift: Hashable, Sendable {
        /// Nil for a lift the program didn't have.
        public var slotKey: String?
        public var exercise: String
        public var sets: Int

        public init(slotKey: String?, exercise: String, sets: Int) {
            self.slotKey = slotKey
            self.exercise = exercise
            self.sets = sets
        }
    }

    public struct Day: Hashable, Sendable {
        public var key: String
        public var lifts: [Lift]

        public init(key: String, lifts: [Lift]) {
            self.key = key
            self.lifts = lifts
        }
    }

    /// What the change needs to know about the lifter.
    public struct Lifter {
        public var experience: Experience
        /// Nil when they never said.
        public var age: Int?
        public var goal: Goal
        public var exercise: (String) -> ExerciseInput?
        /// Lifts to add for a muscle when its own are full, best first, all ones the lifter can do.
        public var liftsToAdd: (Muscle) -> [String]
        /// How long one set of a lift takes with its rest, in seconds.
        public var setSeconds: (Lift) -> Int

        public init(
            experience: Experience, age: Int?, goal: Goal, exercise: @escaping (String) -> ExerciseInput?,
            liftsToAdd: @escaping (Muscle) -> [String], setSeconds: @escaping (Lift) -> Int
        ) {
            self.experience = experience
            self.age = age
            self.goal = goal
            self.exercise = exercise
            self.liftsToAdd = liftsToAdd
            self.setSeconds = setSeconds
        }
    }

    public static let weeks = 6
    /// The fewest and most sets a week a muscle gains: enough to matter, and few enough to recover from.
    static let added = Bounds(min: 2, max: 6)
    /// The share of its sets a muscle keeps while it holds.
    public static let held = 0.5
    /// Past 60, size goes sooner on fewer sets, so less of it is given up.
    static let heldPast60 = 2.0 / 3
    /// Muscles that most big lifts help. They get so many half sets that way that they may give some under their range.
    static let helpers: Set<MuscleGroup> = [.arms, .shoulders, .glutes]
    /// Sets one lift may hold in a day.
    static let liftSets = 2...5
    /// A day this full gets no more lifts.
    static let mostLifts = 8

    /// The most sets a day grows by once the others have given theirs.
    static let longer = 3
    /// The most a day grows by in seconds, since a big lift's set takes longer than the small one that made room for it.
    static let longerSeconds = 12 * 60

    /// The week with the muscles brought up. The same week back when nothing can move.
    /// - Parameter muscles: each muscle to bring up, or the parts of one trained together, as the back's are.
    public static func plan(_ days: [Day], muscles: [[Muscle]], for lifter: Lifter) -> [Day] {
        var week = Week(days: days, muscles: muscles.flatMap(\.self), lifter: lifter)
        for parts in muscles { week.raise(parts) }
        return week.days == days ? days : week.ordered
    }

    /// Hard sets a week for one muscle, a helper set counted half.
    public static func sets(of muscle: Muscle, in days: [Day], exercise: (String) -> ExerciseInput?) -> Double {
        days.flatMap(\.lifts).reduce(0) { sum, lift in
            let credit = exercise(lift.exercise).flatMap { input in
                MuscleCredits(input).muscles.first { $0.0 == muscle }?.1
            }
            return sum + (credit ?? 0) * Double(lift.sets)
        }
    }

    /// Hard sets a week for every muscle group.
    public static func groups(in days: [Day], exercise: (String) -> ExerciseInput?) -> [MuscleGroup: Double] {
        var totals: [MuscleGroup: Double] = [:]
        for lift in days.flatMap(\.lifts) {
            guard let input = exercise(lift.exercise) else { continue }
            for (group, credit) in MuscleCredits(input).groups {
                totals[group, default: 0] += credit * Double(lift.sets)
            }
        }
        return totals
    }
}
