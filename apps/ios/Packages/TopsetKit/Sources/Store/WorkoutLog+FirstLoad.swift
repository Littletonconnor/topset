import Contracts
import Foundation
import SwiftData
import Training

/// What the lifts opened or finished together read the same: the lifter, each
/// lift's figures, how well the lifter knows near failure, and the sessions
/// their first guesses come from. One is made for those lifts and let go with
/// them, so nothing in it goes stale.
@MainActor
public final class FirstLoadReads {
    private var hardSessions: Int?
    private var histories: [String: [Exposure]] = [:]
    /// Nil until read; a lifter with no profile, or no weigh-in, is a read that found nothing.
    private var athlete: Athlete??
    private var bodyweight: Double??
    private var stats: [String: ExerciseStats] = [:]
    /// The lifts whose figures were looked for, found or not.
    private var statsRead: Set<String> = []

    public init() {}

    func athlete(_ read: () -> Athlete?) -> Athlete? {
        let found = athlete ?? read()
        athlete = .some(found)
        return found
    }

    func bodyweight(_ read: () -> Double?) -> Double? {
        let found = bodyweight ?? read()
        bodyweight = .some(found)
        return found
    }

    func stats(of id: String, _ read: () -> ExerciseStats?) -> ExerciseStats? {
        if !statsRead.contains(id) { keep([id: read()].compactMapValues(\.self), for: [id]) }
        return stats[id]
    }

    func keep(_ found: [String: ExerciseStats], for ids: Set<String>) {
        statsRead.formUnion(ids)
        stats.merge(found) { _, new in new }
    }

    func nearFailure(_ read: () -> Int) -> Int {
        let sessions = hardSessions ?? read()
        hardSessions = sessions
        return sessions
    }

    func exposures(of id: String, _ read: () -> [Exposure]) -> [Exposure] {
        let sessions = histories[id] ?? read()
        histories[id] = sessions
        return sessions
    }

    func keep(_ sessions: [Exposure], of id: String) { histories[id] = sessions }

    /// Every session of the lift, when the ones read are known to be all there are.
    func wholeHistory(of id: String) -> [Exposure]? {
        histories[id].flatMap { $0.count < ExerciseStatsQuery.recentSessions ? $0 : nil }
    }
}

extension WorkoutLog {
    /// The same log, for opening several lifts at one moment: what their first loads share is read once.
    public func readingOnce(_ reads: FirstLoadReads = FirstLoadReads()) -> WorkoutLog {
        var log = self
        log.firstReads = reads
        return log
    }

    /// Reads now what these lifts will ask for: their figures, the lifter, and
    /// for the ones to calibrate, their sessions and those of the lifts their
    /// first guess comes from. Called before a workout's first row is written
    /// or deleted, because with changes waiting to be saved SwiftData weighs
    /// every read against each of them, which an older iPhone feels.
    func readAhead(of lifts: Set<String>, calibrating: (String, ExerciseStats?) -> Bool, before date: Date) {
        guard let firstReads else { return }
        // A lift can open from what a harder version of it shows.
        let figures = lifts.union(lifts.flatMap { HarderLift.of[$0] ?? [] })
        firstReads.keep(ExerciseStatsQuery.stats(for: figures, in: context), for: figures)
        _ = lifter
        let unsure = lifts.filter { calibrating($0, stats(of: $0)) }
        guard !unsure.isEmpty else { return }
        _ = latestBodyweight
        _ = firstReads.nearFailure { nearFailureSessions() }
        for id in Set(unsure.flatMap(Self.calibrationChain)) { _ = recentExposures(of: id, before: date) }
    }

    /// The lifter on this phone.
    var lifter: Athlete? {
        if let gathering { return gathering.lifter }
        let read = { Profile(context: context).current() }
        return firstReads?.athlete(read) ?? (firstReads == nil ? read() : nil)
    }

    var latestBodyweight: Double? {
        let read = { BodyQuery.latestBodyweight(in: context) }
        return firstReads?.bodyweight(read) ?? (firstReads == nil ? read() : nil)
    }

    /// A lift's figures, or nil when it was never logged.
    func stats(of id: String) -> ExerciseStats? {
        let read = { ExerciseStatsQuery.stats(for: id, in: context) }
        return firstReads?.stats(of: id, read) ?? (firstReads == nil ? read() : nil)
    }

    /// A lift's latest sessions before `date`, as many as calibration weighs.
    func recentExposures(of id: String, before date: Date) -> [Exposure] {
        let read = { ExerciseStatsQuery.exposures(of: id, before: date, in: context).map(\.exposure) }
        return firstReads?.exposures(of: id, read) ?? read()
    }

    /// The load a lift opens at before its first set: Topset's first guess at
    /// the lifter's strength, on the light side, for the top of the reps at
    /// the planned effort. It comes from a lift already logged, or from body
    /// weight and experience. A new lifter with neither starts at the lightest
    /// load the gym has. Anyone else picks their own first weight, which they
    /// know better than a guess from nothing. Nil for a lift that isn't
    /// weight and reps, or one with a next load of its own.
    func firstLoad(
        _ exercise: CatalogExercise, target: (reps: Double?, rpe: Double?), gym: GymInput, on date: Date
    ) -> Double? {
        guard exercise.tracking == .weightReps, let input = Self.calibrationInput(exercise.id),
            let known = calibration(of: exercise.id, before: date),
            known.source != .floor || lifter?.experience == .new
        else { return nil }
        let load = Calibrate.load(known, target: (Int(target.reps ?? 8), target.rpe ?? 8), exercise: input, gym: gym)
        return load > 0 ? load : nil
    }

    /// Why a first load is what it is.
    static var firstLoadReason: String { String(localized: "Light on purpose. It moves up as you log.") }
}
