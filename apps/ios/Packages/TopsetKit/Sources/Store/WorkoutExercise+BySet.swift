import Training

extension WorkoutSet {
    /// The reps the program asks of this set alone; nil when it goes by its lift's.
    public var ownReps: Bounds? {
        get {
            guard let repsMin, let repsMax else { return nil }
            return Bounds(min: repsMin, max: repsMax)
        }
        set { (repsMin, repsMax) = (newValue?.min, newValue?.max) }
    }
}

extension WorkoutExercise {
    /// Whether the program gives each set a weight and reps of its own, as 5/3/1 does.
    public var isSetBySet: Bool { sets.contains { $0.ownReps != nil } }

    /// "200 × 5, 235 × 5, 265 × 5+", as planned; nil when every set is the same.
    var setsText: String? {
        let work = orderedSets.filter { $0.ownReps != nil }
        guard !work.isEmpty else { return nil }
        return PlanText.each(
            work.compactMap { set in set.ownReps.map { BySet.Dose(reps: $0, loadLb: set.plannedLoadLb) } },
            pastReps: amrapLast)
    }

    /// Whether its sets say how the lift is going: one done set by set that stopped
    /// early may have left out its heaviest.
    var isJudged: Bool {
        !isSetBySet || sets.count { $0.isLogged && $0.type.isWork } >= plannedSets
    }

    /// Moves the sets in `moving` with the lift's weight, from `planned` to `next`:
    /// one lighter than the heaviest keeps its share of it. Returns what each had.
    func shift(
        _ moving: [WorkoutSet], from planned: Double?, to next: Double, snap: (Double) -> Double
    ) -> [(set: WorkoutSet, loadLb: Double)] {
        moving.compactMap { set in
            guard let load = set.loadLb else { return nil }
            let isLighter = set.ownReps != nil && planned.map { $0 > 0 && load < $0 } == true
            set.loadLb = isLighter ? min(next, snap(load / (planned ?? load) * next)) : next
            return (set, load)
        }
    }
}
