import Foundation
import SwiftData
import Training

/// The last offset learned, by database and cut-off. A workout's offset reads
/// only sets from before it started, so logging, rating and adding lifts to
/// it never changes the answer: the scan runs once a workout, when it opens
/// (`calibratingLifts(in:)`), and every set after reads it remembered.
/// A set edited in an earlier workout counts from the next workout on.
@MainActor
enum RatingOffsetMemo {
    static var last: (context: ModelContext, before: Date, offset: RatingOffset)?
}

extension WorkoutLog {
    /// Sets read to learn the rating offset: 8 weeks of a lifter who logs a
    /// lot is a few hundred.
    static let ratingOffsetScan = 1500

    /// How far the lifter's ratings run from the truth, learned from every
    /// lift's logged sets in the 8 weeks before `date`: a later set that
    /// beat what a rating said was possible, or a set to failure that fell
    /// short of it. Scanned once a workout, then remembered.
    public func ratingOffset(before date: Date = .now) -> RatingOffset {
        if let last = RatingOffsetMemo.last, last.context === context, last.before == date { return last.offset }
        let offset = learnOffset(before: date)
        RatingOffsetMemo.last = (context, date, offset)
        return offset
    }

    private func learnOffset(before date: Date) -> RatingOffset {
        let from = Calendar.current.date(byAdding: .day, value: -RatingOffset.windowDays, to: date) ?? date
        var descriptor = FetchDescriptor<WorkoutSet>(
            predicate: #Predicate { set in
                set.completedAt != nil && set.rpe != nil && (set.completedAt ?? from) >= from
                    && (set.completedAt ?? date) < date
            },
            sortBy: [SortDescriptor(\.completedAt, order: .reverse)])
        descriptor.fetchLimit = Self.ratingOffsetScan
        descriptor.propertiesToFetch = [\.loadLb, \.reps, \.rpe, \.typeRaw, \.completedAt]
        descriptor.relationshipKeyPathsForPrefetching = [\.exercise]
        let sets = (try? context.fetch(descriptor)) ?? []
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
        let experience = Profile(context: context).current()?.experience ?? .intermediate
        return RatingOffset.learn(lifts: byLift, experience: experience, asOf: LocalDate.string(for: date))
    }

    /// The whole reps to read this workout's ratings by: the offset from
    /// every set before it started.
    public func appliedOffset(for workout: Workout?) -> Double {
        ratingOffset(before: workout?.startedAt ?? .now).applied
    }
}
