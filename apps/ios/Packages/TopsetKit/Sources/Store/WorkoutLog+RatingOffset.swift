import Foundation
import SwiftData
import Training

/// The offsets learned, by database and cut-off, newest last. A workout's offset reads
/// only sets from before it started, so logging, rating and adding lifts to
/// it never changes the answer: it is learned once a workout, off the main
/// actor when the workout opens (`learnRatingOffset(for:)`), and every tap
/// after reads it remembered. A set edited in an earlier workout counts from
/// the next workout on. More than one, so finishing or correcting another
/// workout never makes a tap in the running one read its history again.
@MainActor
enum RatingOffsetMemo {
    private static var known: [(context: ModelContext, before: Date, offset: RatingOffset)] = []
    private static let most = 6

    static func offset(in context: ModelContext, before date: Date) -> RatingOffset? {
        known.last { $0.context === context && $0.before == date }?.offset
    }

    static func remember(_ offset: RatingOffset, in context: ModelContext, before date: Date) {
        known.removeAll { $0.context !== context || $0.before == date }
        known.append((context, date, offset))
        if known.count > most { known.removeFirst() }
    }
}

/// Reads 8 weeks of rated sets and learns the offset from them, on whichever
/// context it is given, so it can run on a context of its own off the main
/// actor.
enum RatingOffsetScan {
    /// Sets read to learn the rating offset: 8 weeks of a lifter who logs a
    /// lot is a few hundred.
    static let limit = 1500

    static func learn(in context: ModelContext, before date: Date, experience: Experience) -> RatingOffset {
        let from = Calendar.current.date(byAdding: .day, value: -RatingOffset.windowDays, to: date) ?? date
        var descriptor = FetchDescriptor<WorkoutSet>(
            predicate: #Predicate { set in
                set.completedAt != nil && set.rpe != nil && (set.completedAt ?? from) >= from
                    && (set.completedAt ?? date) < date
            },
            sortBy: [SortDescriptor(\.completedAt, order: .reverse)])
        descriptor.fetchLimit = limit
        descriptor.relationshipKeyPathsForPrefetching = [\.exercise]
        let sets = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        // One lift in one workout is one session: read its lift and day once,
        // not once a set. A discarded workout is deleted with its sets.
        var sessions: [ObjectIdentifier: (lift: String, day: String, sets: [RatingOffset.Set])] = [:]
        for set in sets {
            guard let exercise = set.exercise else { continue }
            let key = ObjectIdentifier(exercise)
            let row = RatingOffset.Set(loadLb: set.loadLb ?? 0, reps: set.reps, rpe: set.rpe, type: set.typeRaw)
            if sessions[key] != nil {
                sessions[key]?.sets.append(row)
            } else if let day = exercise.workout?.localDate {
                sessions[key] = (exercise.exerciseID, day, [row])
            }
        }
        var lifts: [String: [String: [RatingOffset.Set]]] = [:]
        for session in sessions.values { lifts[session.lift, default: [:]][session.day, default: []] += session.sets }
        let byLift = lifts.values.map { days in
            days.map { RatingOffset.Session(localDate: $0.key, sets: $0.value) }.sorted { $0.localDate < $1.localDate }
        }
        return RatingOffset.learn(lifts: byLift, experience: experience, asOf: LocalDate.string(for: date))
    }
}

extension RatingOffset {
    /// Nothing learned yet: ratings read as logged.
    static let unlearned = RatingOffset(reps: 0, spread: 1, sessions: 0)
}

extension WorkoutLog {
    /// How far the lifter's ratings run from the truth, learned from every
    /// lift's logged sets in the 8 weeks before `date`: a later set that
    /// beat what a rating said was possible, or a set to failure that fell
    /// short of it. Remembered once learned; learned here, on the main actor,
    /// only when nothing is remembered for `date`.
    public func ratingOffset(before date: Date = .now) -> RatingOffset {
        if let known = knownOffset(before: date) { return known }
        let offset = RatingOffsetScan.learn(in: context, before: date, experience: experience)
        RatingOffsetMemo.remember(offset, in: context, before: date)
        return offset
    }

    /// Learns the offset for `workout` on a context of its own, off the main
    /// actor, so opening a workout never waits on 8 weeks of sets. Taps read
    /// it from then on.
    public func learnRatingOffset(for workout: Workout) async {
        let date = workout.startedAt
        guard knownOffset(before: date) == nil else { return }
        save()
        let container = context.container
        let experience = experience
        let offset = await Task.detached(priority: .userInitiated) {
            RatingOffsetScan.learn(in: ModelContext(container), before: date, experience: experience)
        }.value
        RatingOffsetMemo.remember(offset, in: context, before: date)
    }

    /// The offset already learned for `date`, or nil. Never reads sets.
    func knownOffset(before date: Date) -> RatingOffset? {
        RatingOffsetMemo.offset(in: context, before: date)
    }

    /// What a tap reads ratings through: the offset learned for the workout,
    /// or none while it is still being learned.
    func tapOffset(for workout: Workout?) -> RatingOffset {
        knownOffset(before: workout?.startedAt ?? .now) ?? .unlearned
    }

    /// The whole reps to read this workout's ratings by: the offset from
    /// every set before it started.
    public func appliedOffset(for workout: Workout?) -> Double {
        tapOffset(for: workout).applied
    }

    private var experience: Experience {
        Profile(context: context).current()?.experience ?? .intermediate
    }
}
