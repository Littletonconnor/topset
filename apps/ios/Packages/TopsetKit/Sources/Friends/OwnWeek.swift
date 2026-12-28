import Contracts
import Foundation
import Store
import SwiftData
import Training

/// The lifter's own training this week as the phone knows it, so they have
/// pulled the rope or moved up the trail the moment a workout is saved.
struct OwnWeek: Equatable {
    /// The days they lifted, oldest first.
    var days: [String] = []
    /// Working sets finished, warm-ups left out.
    var sets = 0
    /// Of those, the ones in the newest workout.
    var newestSets = 0
    /// How far they walked and ran.
    var metres: Double = 0
    /// Whole minutes of every kind of cardio.
    var cardioMinutes = 0
    /// How many workouts the program they are on plans this week; nil with none, or in the week it starts part way.
    var planned: Int?
    /// Each day read, for a challenge that runs on other days than this week's.
    var log: [String: Day] = [:]
    /// The first day in `log`.
    var since = ""

    /// What one day added.
    struct Day: Equatable {
        var sets = 0.0
        var metres = 0.0
        var cardioSeconds = 0.0
        var lifted = false
    }

    /// What some days add up to.
    struct Total: Equatable {
        var days = 0
        var sets = 0
        var metres = 0.0
        var minutes = 0
    }

    /// From one day to another; nil when it starts before the days that were read.
    func total(from: String, to: String) -> Total? {
        guard !since.isEmpty, from >= since else { return nil }
        let days = log.filter { $0.key >= from && $0.key <= to }.values
        return Total(
            days: days.count { $0.lifted }, sets: Int(days.reduce(0) { $0 + $1.sets }.rounded()),
            metres: days.reduce(0) { $0 + $1.metres },
            minutes: Int((days.reduce(0) { $0 + $1.cardioSeconds } / 60).rounded()))
    }

    /// A challenge reaching further back than this shows the server's count, so this stays a quick read.
    static let mostDaysBack = 28

    /// - Parameter challenges: the days read go back to the first of those that are on, not only to Monday.
    static func read(
        in context: ModelContext, for challenges: ChallengesRecord = .empty, now: Date = .now
    ) -> OwnWeek {
        let interval = WeekDays(containing: now).interval
        let start = firstDay(of: challenges, now: now).map { min($0, interval.start) } ?? interval.start
        // One read for lifts and outings alike, their exercises with them: walking each workout's
        // exercises and their sets reads the store once for every one of them.
        var read = WorkoutQuery.sets(in: DateInterval(start: start, end: interval.end))
        read.relationshipKeyPathsForPrefetching = [\.exercise]
        let sets = Diagnostics.attempt { try context.fetch(read) } ?? []
        var metres = 0.0
        var cardioSeconds = 0.0
        var log: [String: Day] = [:]
        var lifts: [String: (workout: Workout, sets: Double)] = [:]
        for group in Dictionary(grouping: sets, by: { $0.exercise?.persistentModelID }).values {
            guard let exercise = group.first?.exercise, let workout = exercise.workout, workout.status == .completed
            else { continue }
            let logged = group.filter(\.isLogged)
            let isThisWeek = workout.startedAt >= interval.start
            if CardioExercises.isCardio(exercise.exerciseID) {
                let done = logged.filter(\.type.isWork)
                let seconds = done.compactMap(\.durationS).reduce(0, +)
                let onFoot = CardioExercises.isOnFoot(exercise.exerciseID)
                let covered = onFoot ? done.compactMap(\.distanceM).reduce(0, +) : 0
                log[workout.localDate, default: Day()].cardioSeconds += seconds
                log[workout.localDate, default: Day()].metres += covered
                if isThisWeek { (cardioSeconds, metres) = (cardioSeconds + seconds, metres + covered) }
            } else {
                // Counted as the server counts them, so the two never disagree about a finished week.
                let sets = Adherence.setsDone(logged.map(\.input))
                log[workout.localDate, default: Day()].sets += sets
                log[workout.localDate, default: Day()].lifted = true
                if isThisWeek { lifts[workout.id, default: (workout, 0)].sets += sets }
            }
        }
        let newest = lifts.values.max { $0.workout.startedAt < $1.workout.startedAt }
        return OwnWeek(
            days: Set(lifts.values.map { $0.workout.localDate }).sorted(),
            sets: Int(lifts.values.reduce(0) { $0 + $1.sets }.rounded()),
            newestSets: Int((newest?.sets ?? 0).rounded()), metres: metres,
            cardioMinutes: Int((cardioSeconds / 60).rounded()),
            planned: planned(in: context, monday: interval.start, now: now),
            log: log, since: LocalDate.string(for: start))
    }

    /// The first day any challenge counted from the phone started.
    private static func firstDay(of challenges: ChallengesRecord, now: Date) -> Date? {
        let today = LocalDate.string(for: now)
        let started = (challenges.running + challenges.invites).filter {
            [.week, .miles, .minutes].contains($0.kind) && $0.startsOn <= today
        }
        return started.map(\.startsOn).filter { ChallengeText.days(from: $0, to: today) <= mostDaysBack }.min()
            .flatMap { LocalDate.date(from: $0) }
    }

    private static func planned(in context: ModelContext, monday: Date, now: Date) -> Int? {
        guard
            let program = Diagnostics.attempt({ try context.fetch(ProgramQuery.active()) })?.first,
            let plan = program.current?.plan, let calendar = program.calendar,
            calendar.hasStarted(now: monday), calendar.week(of: now) <= calendar.weeks
        else { return nil }
        return plan.days.count
    }
}
