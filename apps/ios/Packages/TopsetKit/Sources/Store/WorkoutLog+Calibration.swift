import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// Where Topset stands on this lift. A lift the catalog doesn't know
    /// can't be calibrated, so it counts as known and follows the plain
    /// rules: no in-session load moves, no larger first steps.
    /// Pass `own` when the lift's recent sessions are already read, and
    /// `offset` when the rating offset is, so they aren't read twice.
    public func calibrationState(
        of exercise: WorkoutExercise, nearFailure: Int? = nil, own: [Exposure]? = nil, offset: RatingOffset? = nil
    ) -> CalibrationState {
        calibration(of: exercise, nearFailure: nearFailure, own: own, offset: offset)?.state ?? .calibrated
    }

    /// The lifts in this workout Topset isn't sure of yet, by exercise id,
    /// with how far along each is. Their working sets move their loads and
    /// their page says "Finding its weight". Reads each lift's history, so screens
    /// call it when the workout opens or its lifts change, never on a tap.
    public func calibratingLifts(in workout: Workout) -> [String: CalibrationState] {
        unsureLifts(in: workout).mapValues(\.state)
    }

    /// The same lifts with their whole calibration: how far along, and where
    /// the first guess came from, for Why this weight. Remembers every lift's,
    /// so logging its sets reads no history (`knownCalibration`).
    public func unsureLifts(in workout: Workout) -> [String: Calibration] {
        let nearFailure = firstReads?.nearFailure { nearFailureSessions() } ?? nearFailureSessions()
        let offset = knownOffset(before: workout.startedAt)
        var unsure: [String: Calibration] = [:]
        var known: [String: Calibration] = [:]
        var seen: Set<String> = []
        for exercise in workout.exercises where seen.insert(exercise.exerciseID).inserted {
            guard let calibration = calibration(of: exercise, nearFailure: nearFailure, offset: offset) else {
                continue
            }
            known[exercise.exerciseID] = calibration
            if calibration.state != .calibrated { unsure[exercise.exerciseID] = calibration }
        }
        CalibrationMemo.last = .init(
            context: context, before: workout.startedAt, offset: (offset ?? .unlearned).applied, lifts: known)
        return unsure
    }

    /// How sure Topset is of this lift's strength, from its sessions before
    /// this workout. With none, the first guess follows the same chain as
    /// the server: a related lift the lifter has logged (bench from squat),
    /// then bodyweight, sex and experience from the profile, then the
    /// floor. Nil for an exercise the catalog doesn't know. Pass
    /// `nearFailure` and `offset` when asking for several lifts, so each is read once.
    public func calibration(
        of exercise: WorkoutExercise, nearFailure: Int? = nil, own: [Exposure]? = nil, offset: RatingOffset? = nil
    ) -> Calibration? {
        let started = exercise.workout?.startedAt ?? .now
        return calibration(
            of: exercise.exerciseID, before: started,
            asOf: exercise.workout?.localDate ?? LocalDate.string(for: started),
            known: KnownHistory(nearFailure: nearFailure, own: own, offset: offset))
    }

    /// The same, for a lift outside a workout (its page in History): from
    /// every session before `date`.
    public func calibration(of exerciseID: String, before date: Date = .now) -> Calibration? {
        let own = ExerciseStatsQuery.exposures(of: exerciseID, before: date, in: context, limit: .max)
        return calibration(
            of: exerciseID, before: date, asOf: LocalDate.string(for: date),
            known: KnownHistory(own: own.map(\.exposure), ownLimit: .max))
    }

    /// What a caller has already read, so calibration doesn't read it again.
    private struct KnownHistory {
        var nearFailure: Int?
        /// The lift's own sessions before this workout, newest first.
        var own: [Exposure]?
        /// The lifter's rating offset before this workout.
        var offset: RatingOffset?
        /// The lift's own sessions it reads, newest first. A workout reads the
        /// recent ones to stay quick; a lift's page reads them all, as the
        /// server does, so a lift of years never reads as still settling.
        var ownLimit = ExerciseStatsQuery.recentSessions
    }

    private func calibration(of exerciseID: String, before started: Date, asOf: String, known: KnownHistory)
        -> Calibration?
    {
        guard Catalog.exercise(exerciseID) != nil else { return nil }
        var histories: [String: [Exposure]] = [:]
        for id in Self.calibrationChain(exerciseID) {
            if id == exerciseID, let own = known.own {
                histories[id] = Array(own.prefix(known.ownLimit))
                continue
            }
            let read = { ExerciseStatsQuery.exposures(of: id, before: started, in: context).map(\.exposure) }
            histories[id] = firstReads?.exposures(of: id, read) ?? read()
        }
        let athlete = Profile(context: context).current()
        let lifter = CalibrationLifter(
            experience: athlete?.experience ?? .intermediate, sex: athlete?.sexRaw,
            bodyweightLb: BodyQuery.latestBodyweight(in: context) ?? athlete?.bodyweightLb,
            nearFailureSessions: known.nearFailure ?? firstReads?.nearFailure { nearFailureSessions() }
                ?? nearFailureSessions(),
            ratingOffset: known.offset ?? knownOffset(before: started))
        return Calibrate.many(
            [exerciseID], context: CalibrationContext(lifter: lifter, asOf: asOf), histories: histories,
            exercise: Self.calibrationInput
        )[exerciseID]
    }

    /// The lift and every lift its first guess can come from, nearest first:
    /// incline bench, bench, squat.
    nonisolated static func calibrationChain(_ id: String) -> [String] {
        var chain = [id]
        var from = CalibrationPriors.liftRatios[id]?.from
        while let next = from, !chain.contains(next) {
            chain.append(next)
            from = CalibrationPriors.liftRatios[next]?.from
        }
        return chain
    }

    /// A catalog lift as calibration reads it; nil outside the catalog.
    nonisolated static func calibrationInput(_ id: String) -> CalibrationExercise? {
        guard let catalog = Catalog.exercise(id) else { return nil }
        return CalibrationExercise(
            id: catalog.id, loadingType: catalog.loadingType, tracking: catalog.tracking, mechanic: catalog.mechanic,
            movementPattern: catalog.movementPattern ?? "")
    }

    /// Recent workouts with a set logged at RPE 9 or harder: how well the
    /// lifter knows what near failure feels like. Calibration stops counting
    /// at `nearFailureCap`, so only the latest sets are read.
    public func nearFailureSessions() -> Int {
        var descriptor = FetchDescriptor<WorkoutSet>(
            predicate: #Predicate { $0.completedAt != nil && ($0.rpe ?? 0) >= 9 },
            sortBy: [SortDescriptor(\.completedAt, order: .reverse)])
        descriptor.fetchLimit = Self.nearFailureScan
        descriptor.relationshipKeyPathsForPrefetching = [\.exercise]
        let sets = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        // Each workout is a read of its own, so it stops at the cap.
        var workouts: Set<PersistentIdentifier> = []
        for set in sets where workouts.count < Self.nearFailureCap {
            if let workout = set.exercise?.workout { workouts.insert(workout.persistentModelID) }
        }
        return workouts.count
    }

    /// Calibration's rir bias stops changing after this many sessions.
    static let nearFailureCap = 6
    /// Hard sets read to find them: ten a workout covers the cap.
    static let nearFailureScan = 60
}
