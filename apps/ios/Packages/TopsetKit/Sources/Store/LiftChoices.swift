import Foundation
import SwiftData
import Training

/// The lifts an empty workout offers: the lifter's own, each with the set it opens on, then a few good ones to start
/// with while they have few of their own.
public struct LiftChoices: Equatable, Sendable {
    public struct Lift: Identifiable, Equatable, Sendable {
        public let id: String
        public let name: String
        /// "190 lb × 6", the set it opens on; nil for a lift never logged.
        public let figure: String?
    }

    public var own: [Lift] = []
    public var starters: [Lift] = []

    public init() {}

    /// As many as fit on the page without scrolling.
    static let most = 6
    /// Fewer lifts of the lifter's own than this get starters under them.
    static let enough = 4
    /// How far back "the lifts you do" looks.
    static let days = 56

    /// The lifts most people build on, a barbell and a cable first, then what a home gym or no gym at all has.
    static let starterIDs = [
        "barbell-bench-press", "back-squat", "barbell-row", "overhead-press", "lat-pulldown", "barbell-curl",
        "dumbbell-bench-press", "goblet-squat", "dumbbell-romanian-deadlift", "dumbbell-curl", "push-up",
        "bodyweight-squat", "pull-up", "plank",
    ]

    /// The lifts done in the most workouts first. Those done today or yesterday go after the rest, since the lifter
    /// has most likely come for something else.
    static func order(_ done: [String: Int], last: [String: Date], on date: Date, calendar: Calendar = .current)
        -> [String]
    {
        let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: date)) ?? date
        let isFresh = { (id: String) in (last[id] ?? .distantPast) < yesterday }
        return done.keys.sorted { one, other in
            if isFresh(one) != isFresh(other) { return isFresh(one) }
            let (ones, others) = (done[one, default: 0], done[other, default: 0])
            // The same order every time, whatever order the dictionary has.
            return ones == others ? one < other : ones > others
        }
    }
}

extension WorkoutLog {
    /// What an empty workout offers, read once as it opens.
    public func liftChoices(for athlete: Athlete?, on date: Date = .now) -> LiftChoices {
        // One tap's worth of reading: the lifter and their gym are read once, not again for each lift.
        asOne { $0.offered(athlete, on: date) }
    }

    private func offered(_ athlete: Athlete?, on date: Date) -> LiftChoices {
        let gym = GymLifts(lifter?.defaultGym)
        let (done, last) = recentLifts(before: date)
        let own = LiftChoices.order(done, last: last, on: date).lazy
            .filter { gym.has($0) }.compactMap { Catalog.exercise($0) }.filter(\.isLift)
            .prefix(LiftChoices.most)
        var choices = LiftChoices()
        choices.own = own.map { exercise in
            let opening = FreeOpening(exercise, for: athlete, on: date, in: self)
            return .init(id: exercise.id, name: exercise.name, figure: opening.figure(of: exercise))
        }
        guard choices.own.count < LiftChoices.enough else { return choices }
        let known = Set(choices.own.map(\.id))
        choices.starters = LiftChoices.starterIDs.filter { !known.contains($0) && gym.has($0) }
            .prefix(LiftChoices.most - known.count)
            .compactMap { Catalog.exercise($0) }
            .map { .init(id: $0.id, name: $0.name, figure: nil) }
        return choices
    }

    /// In how many workouts each lift was done lately, and when last. A HIIT workout's moves are its own.
    private func recentLifts(before date: Date) -> (done: [String: Int], last: [String: Date]) {
        let since = date.addingTimeInterval(-Double(LiftChoices.days) * 86_400)
        let completed = Workout.Status.completed.rawValue
        var descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw == completed && $0.startedAt >= since && $0.startedAt <= date })
        descriptor.relationshipKeyPathsForPrefetching = [\.exercises]
        var (done, last): ([String: Int], [String: Date]) = ([:], [:])
        for workout in Diagnostics.attempt({ try context.fetch(descriptor) }) ?? [] {
            for id in Set(workout.exercises.filter { !$0.isCircuit }.map(\.exerciseID)) {
                done[id, default: 0] += 1
                last[id] = max(last[id] ?? .distantPast, workout.startedAt)
            }
        }
        return (done, last)
    }
}
