// Fits a ready-made program to a gym and a lifter's limits, and keeps every
// muscle in its weekly range after the swaps.

extension ReadyPrograms {
    /// What fitting needs to know about the lifter and their gym.
    public struct Lifter {
        /// The exercise's muscles, or nil when the catalog lacks it.
        public var exercise: (String) -> ExerciseInput?
        /// The gym has what it needs and no limit rules it out.
        public var canDo: (String) -> Bool
        public var experience: Experience

        public init(
            experience: Experience, exercise: @escaping (String) -> ExerciseInput?,
            canDo: @escaping (String) -> Bool
        ) {
            self.experience = experience
            self.exercise = exercise
            self.canDo = canDo
        }
    }

    /// Sets one lift may hold in a day.
    static let liftSets = 2...5

    /// Fewer lifts than this isn't a workout worth a trip.
    static let dayLifts = 3

    /// The program for up to this many days, fitted. Where the gym or a limit
    /// leaves a day with too little to do, a shorter week takes its place.
    public func week(_ program: Program, days: Int, for lifter: Lifter) -> [Day] {
        let longest = program.version(days: days)
        let versions = program.versions.filter { $0.days.count <= longest.days.count }.reversed()
        var week: [Day] = []
        for version in versions {
            week = fitted(version, goal: program.goal, to: lifter)
            if week.count == version.days.count, week.allSatisfy({ $0.lifts.count >= Self.dayLifts }) { break }
        }
        return week
    }

    /// Whether a program leaves the lifter a real workout on each day. One split into a back day and a chest
    /// day has nothing for the back in a gym with nothing to pull on.
    public func suits(_ program: Program, lifter: Lifter) -> Bool {
        program.version(days: 0).days.allSatisfy { swapped($0, for: lifter).lifts.count >= Self.dayLifts }
    }

    /// The version's days with each lift the lifter can't do swapped for its
    /// best stand-in, then sets moved by ones until each muscle is in range.
    /// With everything in the gym the days come back as written.
    public func fitted(_ version: Version, goal: Goal, to lifter: Lifter) -> [Day] {
        let days = version.days.map { swapped($0, for: lifter) }.filter { !$0.lifts.isEmpty }
        return Balance(days: days, goal: goal, lifter: lifter).balanced()
    }

    /// Each lift, or the first swap the lifter can do that the day doesn't
    /// already hold. When every stand-in is taken, its sets go onto one of them.
    private func swapped(_ day: Day, for lifter: Lifter) -> Day {
        let kept = Set(day.lifts.map(\.exercise).filter(lifter.canDo))
        var lifts: [Lift] = []
        for lift in day.lifts {
            if kept.contains(lift.exercise) {
                lifts.append(lift)
                continue
            }
            let standIns = (self.lifts[lift.exercise]?.swaps ?? []).filter(lifter.canDo)
            let taken = kept.union(lifts.map(\.exercise))
            if let free = standIns.first(where: { !taken.contains($0) }) {
                var swap = lift
                swap.exercise = free
                lifts.append(swap)
            } else if let index = lifts.firstIndex(where: { standIns.contains($0.exercise) }) {
                lifts[index].sets = min(Self.liftSets.upperBound, lifts[index].sets + lift.sets)
            }
        }
        return Day(name: day.name, lifts: lifts)
    }

    /// The weekly sets each group should land in: none too few on a strength
    /// block, 4 or more on two days or a program that trades sets for time, else Topset's usual range.
    public static func range(_ group: MuscleGroup, goal: Goal, days: Int, experience: Experience) -> Bounds {
        guard var range = PeriodVolume.groupTargets[group] else { return Bounds(min: 0, max: .infinity) }
        if goal == .strength || range.min == 0 {
            range.min = 0
        } else if days <= 2 || goal == .general {
            range.min = ProgramFit.keepSets
        } else {
            range.min = ProgramFit.groupFloor(range, weeks: ProgramFit.stintWeeks + 1, experience: experience)
        }
        return range
    }

    /// Weekly hard sets per group, a helper set counted half.
    public static func sets(_ days: [Day], exercise: (String) -> ExerciseInput?) -> [MuscleGroup: Double] {
        var totals: [MuscleGroup: Double] = [:]
        for lift in days.flatMap(\.lifts) {
            guard let input = exercise(lift.exercise) else { continue }
            for (group, credit) in MuscleCredits(input).groups {
                totals[group, default: 0] += credit * Double(lift.sets)
            }
        }
        return totals
    }

    /// Whether every group is in its range.
    public static func inRange(
        _ days: [Day], goal: Goal, experience: Experience, exercise: (String) -> ExerciseInput?
    ) -> Bool {
        let totals = sets(days, exercise: exercise)
        return MuscleGroup.allCases.allSatisfy { group in
            let range = range(group, goal: goal, days: days.count, experience: experience)
            return (range.min...range.max).contains(totals[group] ?? 0)
        }
    }
}
