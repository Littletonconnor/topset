import Contracts
import Foundation
import Training

/// What every first guess reads the same: how well the lifter knows near
/// failure, and the sessions of the lifts the guesses come from. One is made
/// for the lifts opened together and let go with them, so nothing in it goes stale.
@MainActor
public final class FirstLoadReads {
    private var hardSessions: Int?
    private var histories: [String: [Exposure]] = [:]

    public init() {}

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
}

extension WorkoutLog {
    /// The same log, for opening several lifts at one moment: what their first loads share is read once.
    public func readingOnce(_ reads: FirstLoadReads = FirstLoadReads()) -> WorkoutLog {
        var log = self
        log.firstReads = reads
        return log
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
            known.source != .floor || Profile(context: context).current()?.experience == .new
        else { return nil }
        let load = Calibrate.load(known, target: (Int(target.reps ?? 8), target.rpe ?? 8), exercise: input, gym: gym)
        return load > 0 ? load : nil
    }

    /// Why a first load is what it is.
    static var firstLoadReason: String { String(localized: "Light on purpose. It moves up as you log.") }
}
