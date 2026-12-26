import Contracts
import Foundation
import SwiftData
import Training

/// One workout of the program, lift by lift, for everyone running it: the lifter's top sets beside each friend's.
public struct TogetherDay: Equatable, Sendable {
    /// Someone's part of the workout.
    public struct Side: Equatable, Sendable, Identifiable {
        public let person: TogetherWeek.Person
        /// "2026-12-26"; nil while it is still to do.
        public let doneOn: String?
        /// They did it and keep their lifts to themselves.
        public let keepsLifts: Bool

        public var id: String { person.id }
    }

    /// One person's top set on one lift.
    public struct Figure: Equatable, Sendable {
        /// "185 × 5 @ 8"; nil when they did it and keep their weights private.
        public let set: String?
        public let isBest: Bool
    }

    public struct Lift: Equatable, Sendable, Identifiable {
        public let exerciseID: String
        /// By person id; nobody who didn't do it.
        public let figures: [String: Figure]

        public var id: String { exerciseID }
    }

    public let name: String
    public let sides: [Side]
    public let lifts: [Lift]

    init(name: String, sides: [Side], done: [(id: String, lifts: [(exerciseID: String, figure: Figure)])]) {
        self.name = name
        self.sides = sides
        var order: [String] = []
        var figures: [String: [String: Figure]] = [:]
        for person in done {
            for lift in person.lifts {
                if figures[lift.exerciseID] == nil { order.append(lift.exerciseID) }
                // A lift done twice in the workout shows once.
                if figures[lift.exerciseID]?[person.id] == nil {
                    figures[lift.exerciseID, default: [:]][person.id] = lift.figure
                }
            }
        }
        lifts = order.map { Lift(exerciseID: $0, figures: figures[$0] ?? [:]) }
    }
}

extension TogetherDay {
    /// - Parameter dayKey: the workout, from a plate on somebody's pin.
    @MainActor
    public static func read(_ dayKey: String, in week: TogetherWeek, context: ModelContext) -> TogetherDay? {
        let partners = FriendsBook(context: context).state()?.tab.together?.partners ?? []
        let theirs = Dictionary(
            partners.compactMap { partner in
                partner.done.last { $0.dayKey == dayKey }.map { (partner.athleteID, $0) }
            }
        ) { first, _ in first }
        guard let name = week.people.lazy.flatMap(\.places).first(where: { $0.dayKey == dayKey })?.name else {
            return nil
        }
        let mine = week.me.places.first { $0.dayKey == dayKey }?.doneOn
        let sides = week.people.map { person in
            Side(
                person: person, doneOn: person.isMe ? mine : theirs[person.id]?.localDate,
                keepsLifts: theirs[person.id]?.lifts.isEmpty ?? false)
        }
        let own = mine.map { ownLifts(dayKey, on: $0, in: week, context: context) } ?? []
        let friends = week.friends.map { friend in
            (
                id: friend.id,
                lifts: (theirs[friend.id]?.lifts ?? []).map { (exerciseID: $0.exerciseID, figure: Figure($0)) }
            )
        }
        return TogetherDay(name: name, sides: sides, done: [(id: week.me.id, lifts: own)] + friends)
    }

    @MainActor
    private static func ownLifts(
        _ dayKey: String, on day: String, in week: TogetherWeek, context: ModelContext
    ) -> [(exerciseID: String, figure: Figure)] {
        let name = week.me.places.first { $0.dayKey == dayKey }?.name
        let onDay = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(onDay: day)) } ?? []
        // The same workout the week counts: the program's own, or one that names no program but has its name.
        let workout =
            onDay.first { workout in
                (workout.programID ?? week.programID) == week.programID && workout.dayKey == dayKey
            } ?? onDay.first { $0.dayKey == nil && $0.name == name }
        guard let workout else { return [] }
        return workout.orderedExercises.compactMap { exercise in
            let sets = exercise.orderedSets.filter(\.isLogged).map(\.input)
            let top = WorkoutShare.topSet(.init(exerciseID: exercise.exerciseID, name: exercise.name, sets: sets))
            guard !top.isEmpty else { return nil }
            let bestAt = ExerciseStatsQuery.stats(for: exercise.exerciseID, in: context)?.bestAt
            return (
                exercise.exerciseID,
                Figure(set: top, isBest: bestAt.map { LocalDate.string(for: $0) == day } ?? false)
            )
        }
    }
}

extension TogetherDay.Figure {
    /// A friend's top set, written as the lifter's own is.
    init(_ lift: FriendLiftRecord, unit: WeightUnit = .current, effort: EffortScale = .current) {
        self.init(
            set: lift.topSet.map { top in
                let rpe = top.rpe.map { effort.after(Double($0)) } ?? ""
                return "\(loadText(top.loadLb, unit: unit)) × \(top.reps)\(rpe)"
            }, isBest: lift.newBest)
    }
}
