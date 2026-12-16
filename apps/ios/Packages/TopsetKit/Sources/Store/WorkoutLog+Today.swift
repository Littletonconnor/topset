import Foundation
import SwiftData
import Training

/// Today's reading: what the first working set of each lift says about the
/// lifter today. A top set moves its back-offs, and two light first lifts
/// start the later lifts of the same muscles lighter. Each change is one
/// write with Undo, and moves only sets still at the load they were given.
extension WorkoutLog {
    /// What a logged working set changes about today, or nil: the back-offs
    /// after a top set, else a lighter start for later lifts once the first
    /// two lifts both read 5% or more under their estimates.
    @discardableResult
    public func todayLoads(after set: WorkoutSet) -> LoadChange? {
        guard set.isLogged, set.type != .warmup, let exercise = set.exercise, exercise.workout != nil,
            Self.isFirstWorkingSet(set, of: exercise)
        else { return nil }
        let learned = ratingOffset(before: exercise.workout?.startedAt ?? .now)
        return backOffs(after: set, of: exercise, offset: learned.applied)
            ?? lighterStart(after: exercise, offset: learned)
    }

    static func isFirstWorkingSet(_ set: WorkoutSet, of exercise: WorkoutExercise) -> Bool {
        exercise.orderedSets.first { $0.type != .warmup && $0.isLogged }?.id == set.id
    }

    private var gymInput: GymInput {
        Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym
    }

    /// A top set's back-offs from what it showed today: the sets still at
    /// their planned back-off load move.
    private func backOffs(after top: WorkoutSet, of exercise: WorkoutExercise, offset: Double) -> LoadChange? {
        guard let pct = exercise.backoffPct, let workout = exercise.workout, let reps = exercise.repRange,
            let catalog = Catalog.exercise(exercise.exerciseID), let loadLb = top.loadLb, let done = top.reps
        else { return nil }
        let coming = exercise.orderedSets.filter { $0.type != .warmup && !$0.isLogged }
        guard let current = coming.first?.loadLb else { return nil }
        let kit = InSession.Kit(catalog.loadingType, gymInput, assisted: catalog.tracking == .assistedReps)
        guard !kit.assisted else { return nil }
        let next = TodayReading.backOffLoad(
            top: InSession.Rated(loadLb: loadLb, reps: done, rpe: top.rpe),
            plan: TodayReading.BackOffPlan(reps: reps, rpe: exercise.rpeRange, pct: Double(pct), ratingOffset: offset),
            kit: kit)
        guard let moved = TodayReading.backOffs(currentLb: current, nextLb: next), let because = moved.because else {
            return nil
        }
        let moving = coming.filter { $0.loadLb == current }
        let change = LoadChange(because: because, loadLb: next, previous: moving.map { ($0, current) })
        for set in moving { set.loadLb = next }
        commit(workout)
        Diagnostics.note("back-offs set from top set", area: "workout", ["sets": .int(moving.count)])
        return change
    }

    /// Once the second lift with a reading is in and both read light, the
    /// lifts not started yet that train the same muscles start 5% lighter.
    private func lighterStart(after exercise: WorkoutExercise, offset: RatingOffset) -> LoadChange? {
        guard let workout = exercise.workout else { return nil }
        let order = workout.orderedExercises
        let started = order.filter { lift in lift.sets.contains { $0.type != .warmup && $0.isLogged } }
        var lifts: [TodayReading.Lift] = []
        for lift in started where lifts.count(where: { $0.reading != nil }) < 2 {
            lifts.append(TodayReading.Lift(groups: Self.groups(of: lift), reading: reading(of: lift, offset: offset)))
        }
        // Only the moment the second reading arrives decides the day, so it is decided once.
        let read = zip(started, lifts).filter { $0.1.reading != nil }.map(\.0)
        guard read.count == 2, read.last?.id == exercise.id else { return nil }
        let day = TodayReading.day(lifts)
        guard day.light else { return nil }
        return startLighter(order.filter { lift in !lift.sets.contains(where: \.isLogged) }, day: day, in: workout)
    }

    private func startLighter(_ later: [WorkoutExercise], day: TodayReading.Day, in workout: Workout) -> LoadChange? {
        let gym = gymInput
        var previous: [(set: WorkoutSet, loadLb: Double)] = []
        var because: String?
        var first: Double?
        for lift in later {
            guard let planned = lift.targetLoadLb, let catalog = Catalog.exercise(lift.exerciseID) else { continue }
            let kit = InSession.Kit(catalog.loadingType, gym, assisted: catalog.tracking == .assistedReps)
            let start = TodayReading.start(plannedLb: planned, groups: Self.groups(of: lift), day: day, kit: kit)
            guard let reason = start.because else { continue }
            let moving = lift.orderedSets.filter { $0.type != .warmup && $0.loadLb == planned }
            guard !moving.isEmpty else { continue }
            for set in moving {
                previous.append((set, planned))
                set.loadLb = start.loadLb
            }
            because = because ?? reason
            first = first ?? start.loadLb
        }
        guard let because, let first else { return nil }
        commit(workout)
        Diagnostics.note("light day started later lifts lighter", area: "workout", ["sets": .int(previous.count)])
        let lifts = Set(previous.compactMap { $0.set.exercise?.id }).count
        return LoadChange(because: because, loadLb: first, previous: previous, lifts: lifts)
    }

    /// The lift's reading from its first working set against its estimate.
    private func reading(of lift: WorkoutExercise, offset: RatingOffset) -> Double? {
        guard let first = lift.orderedSets.first(where: { $0.type != .warmup && $0.isLogged }),
            let load = first.loadLb, let reps = first.reps, let catalog = Catalog.exercise(lift.exerciseID),
            catalog.tracking == .weightReps, let calibration = calibration(of: lift, offset: offset),
            calibration.state != .finding
        else { return nil }
        return TodayReading.liftReading(
            InSession.Rated(loadLb: load, reps: reps, rpe: first.rpe), e1rmLb: calibration.e1rmLb,
            offset: offset.applied)
    }

    /// The lift's primary muscle groups, as today's reading compares them.
    static func groups(of lift: WorkoutExercise) -> [String] {
        let muscles = Catalog.exercise(lift.exerciseID)?.primaryMuscles ?? []
        return Array(Set(muscles.compactMap { Muscle(rawValue: $0)?.group?.rawValue })).sorted()
    }
}
