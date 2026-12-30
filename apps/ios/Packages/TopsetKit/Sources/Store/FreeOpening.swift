import Foundation
import Training

/// How a lift opens when the lifter adds it by hand: the progression rule's next target when there is one, else a
/// starting plan from their goal. `WorkoutLog.add` fills the sets from it, and the list on an empty workout says its
/// first set, so the two never disagree.
@MainActor
struct FreeOpening {
    let plan: PrescriptionInput
    let loadLb: Double?
    let measure: MeasureRange?
    let because: String?
    /// Last time's sets in words; nil on a lift never logged.
    let lastTime: String?
    /// The working sets, first to last.
    let rows: [Prefill.Row]

    init(_ exercise: CatalogExercise, for athlete: Athlete?, on date: Date, in log: WorkoutLog) {
        let stats = ExerciseStatsQuery.stats(for: exercise.id, in: log.context)
        var plan = StartingPlan.prescription(
            goal: athlete?.goal ?? .general,
            experience: athlete?.experience ?? .intermediate,
            mechanic: exercise.mechanic,
            loadLb: stats?.nextLoadLb
        )
        if let stats, stats.decision != .firstTime {
            plan.sets = stats.nextSets
            plan.reps = stats.nextReps ?? plan.reps
        }
        measure = stats?.nextMeasure ?? MeasureRange.starting(tracking: exercise.tracking, scale: exercise.scale)
        if measure != nil { plan.reps = nil }
        // Never logged: a light first guess, when there is one to make.
        let gym = log.gymInput.forLift(exercise)
        let first =
            stats == nil
            ? log.firstLoad(exercise, target: (plan.reps?.max, plan.rpe?.max), gym: gym, on: date) : nil
        let back = SoreLift.step(exercise, gym: gym, in: log, on: date)
        let own = stats?.nextLoadLb ?? first
        let aim = (reps: plan.reps, rpeMax: plan.rpe?.max)
        let harder = back == nil ? log.startFromHarder(exercise, over: own, target: aim, at: (gym, date)) : nil
        let load = back?.loadLb ?? harder?.loadLb ?? own
        let sets =
            measure.map { Prefill.measuredSets(sets: plan.sets, loadLb: load, measure: $0) }
            ?? Prefill.workingSets(
                .init(
                    sets: plan.sets, reps: plan.reps, loadLb: load,
                    climb: back == nil && harder == nil ? stats?.nextClimb ?? Climb() : Climb()),
                last: stats?.lastSets ?? [])
        self.plan = plan
        loadLb = load
        because = back?.because ?? harder?.because ?? (first != nil ? WorkoutLog.firstLoadReason : nil)
        lastTime = stats.flatMap { exercise.lastTimeText($0.lastSets) }
        rows = OpeningLoad.fewer(sets, share: back?.share ?? 1)
    }

    /// Its first set in words, "190 lb × 6", as the set's own card will have it.
    func figure(of exercise: CatalogExercise) -> String? {
        guard let row = rows.first else { return nil }
        let mode = LoadMode.of(
            exercise.traits, chosen: nil, loaded: rows.contains { ($0.loadLb ?? 0) > 0 }, isNew: lastTime == nil)
        return SetColumns(tracking: exercise.tracking, loadMode: mode, scale: exercise.scale)
            .figure(of: WorkoutSet(position: 1, row: row).input, namesUnit: true)
    }
}
