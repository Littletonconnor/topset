import Contracts
import Foundation
import SwiftData
import Training

/// A running workout cut to the time left. Logged sets always stay; only sets
/// still to do go, and a lift not started can leave the workout.
public struct WorkoutCut {
    struct Removed {
        /// A copy outside the store, put back by Undo.
        let lift: WorkoutExercise
        let sets: [WorkoutSet]
    }

    /// A set taken from a lift that stayed, with that lift's id: the lift itself may be gone by Undo.
    struct Taken {
        let liftID: String
        let set: DeletedSet
    }

    let workout: Workout
    let removed: [Removed]
    let sets: [Taken]
    /// Each lift's planned sets and superset before the cut, by id.
    let before: [String: Before]
    /// Every lift's id in order before the cut.
    let order: [String]
    /// The week's changes to the day the workout already had.
    let changes: Set<String>

    struct Before {
        let slotKey: String?
        let plannedSets: Int
        let superset: String?
        let supersetRestSeconds: Int?
    }

    /// "Lat Pulldown and Barbell Curl left out", "3 lifts left out", "4 sets left out".
    public var headline: String {
        switch removed.count {
        case 0:
            return sets.count == 1
                ? String(localized: "1 set left out") : String(localized: "\(sets.count) sets left out")
        case 1, 2:
            return String(localized: "\(removed.map(\.lift.name).formatted(.list(type: .and))) left out")
        default:
            return String(localized: "\(removed.count) lifts left out")
        }
    }
}

extension WorkoutLog {
    /// The times worth offering for the sets still to do, longest first.
    public static func minutesLeft(in workout: Workout) -> [Int] {
        // Its rounds are cut by finishing early, never by a lift losing its sets.
        guard !workout.isHIIT else { return [] }
        return ShortDay.choicesLeft(lifts(workout, focus: []))
    }

    /// Cuts what is left to `minutes`. Nil when it all fits already.
    public func shorten(_ workout: Workout, to minutes: Int) -> WorkoutCut? {
        let book = ProgramBook(context: context, defaults: defaults)
        let program = book.activeProgram()
        let changes = Set((book.session(of: workout)?.changes ?? []).map(\.id))
        let focus = program?.id == workout.programID ? program?.current?.plan.focus ?? [] : []
        let order = workout.orderedExercises
        let kept = ShortDay.sets(Self.lifts(workout, focus: focus), minutes: minutes)
        let before = Dictionary(
            order.map {
                (
                    $0.id,
                    WorkoutCut.Before(
                        slotKey: $0.slotKey, plannedSets: $0.plannedSets, superset: $0.superset,
                        supersetRestSeconds: $0.supersetRestSeconds)
                )
            }, uniquingKeysWith: { first, _ in first })
        var removed: [WorkoutCut.Removed] = []
        var sets: [WorkoutCut.Taken] = []
        for (lift, count) in zip(order, kept) {
            if count == 0, !lift.sets.contains(where: \.isLogged) {
                removed.append(
                    .init(
                        lift: WorkoutExercise(copying: lift),
                        sets: lift.orderedSets.compactMap { DeletedSet($0)?.remade() }))
                context.delete(lift)
                continue
            }
            let working = lift.orderedSets.filter { $0.type.isWork }
            let extra = working.filter { !$0.isLogged }.suffix(max(0, working.count - count))
            guard !extra.isEmpty else { continue }
            for set in extra {
                if let deleted = DeletedSet(set) { sets.append(.init(liftID: lift.id, set: deleted)) }
                context.delete(set)
            }
            lift.plannedSets = max(1, min(lift.plannedSets, working.count - extra.count))
        }
        guard !removed.isEmpty || !sets.isEmpty else { return nil }
        let gone = Set(removed.map(\.lift.id))
        tidySupersets(order.filter { !gone.contains($0.id) })
        ShortMemory(defaults).cut(workout.id)
        commit(workout)
        Diagnostics.note(
            "workout shortened", area: "workout",
            ["minutes": .int(minutes), "lifts": .int(removed.count), "sets": .int(sets.count)])
        return WorkoutCut(
            workout: workout, removed: removed, sets: sets, before: before, order: order.map(\.id), changes: changes)
    }

    private static func lifts(_ workout: Workout, focus: [String]) -> [ShortDay.Lift] {
        workout.orderedExercises.map { lift in
            let working = lift.sets.filter { $0.type.isWork }
            let rest = lift.superset == nil ? lift.restSeconds : lift.supersetRestSeconds
            return ShortDay.Lift(
                lift.exerciseID, focus: focus, sets: working.count, logged: working.count(where: \.isLogged),
                restSeconds: rest ?? lift.restSeconds ?? Catalog.defaultRest(lift.exerciseID))
        }
    }
}
