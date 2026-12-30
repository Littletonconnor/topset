import Foundation
import SwiftData
import Training

/// Supersets mid-workout: two or more lifts done in turn, one set each, with
/// the rest after the round instead of after every set. A superset is a
/// letter its lifts share, and its lifts always sit next to each other.
/// Each change is one write, queued for sync like a logged set.
extension WorkoutLog {
    /// Makes `lifts` one superset in that order, resting `restSeconds` after
    /// each round (nil: the last lift's usual rest). The superset goes where
    /// the earliest of them was. Lifts that were in the first lift's superset
    /// and aren't listed leave it and follow it on their own; a lift listed
    /// from another superset leaves that one. Fewer than two lifts ungroups.
    /// Returns the superset's letter.
    @discardableResult
    public func arrangeSuperset(_ lifts: [WorkoutExercise], restSeconds: Int?) -> String? {
        // Undo hands back the lifts it held, and one may have been removed since.
        let lifts = lifts.filter { !$0.isGone }
        guard let first = lifts.first, let workout = first.workout else { return nil }
        var seen = Set<String>()
        let chosen = lifts.filter { seen.insert($0.id).inserted }
        let previous = first.superset == nil ? [] : first.supersetLifts
        let leaving = previous.filter { !seen.contains($0.id) }
        for lift in leaving { Self.clearSuperset(lift) }
        guard chosen.count > 1 else {
            for lift in chosen { Self.clearSuperset(lift) }
            tidySupersets(workout.orderedExercises)
            commit(workout)
            return nil
        }
        let letter = first.superset ?? Self.nextLetter(in: workout)
        for lift in chosen {
            lift.superset = letter
            lift.supersetRestSeconds = restSeconds
        }
        let moving = seen.union(leaving.map(\.id))
        let order = workout.orderedExercises
        let before = order.prefix { !seen.contains($0.id) }.filter { !moving.contains($0.id) }
        let beforeIDs = Set(before.map(\.id))
        let after = order.filter { !moving.contains($0.id) && !beforeIDs.contains($0.id) }
        tidySupersets(before + chosen + leaving + after)
        commit(workout)
        Diagnostics.note("superset arranged", area: "workout", ["lifts": .int(chosen.count)])
        return letter
    }

    /// Back to separate lifts, in the same order, logged sets and all.
    /// Returns the lifts it held and its rest, for Undo.
    @discardableResult
    public func ungroup(_ exercise: WorkoutExercise) -> (lifts: [WorkoutExercise], restSeconds: Int?) {
        guard exercise.superset != nil, let workout = exercise.workout else { return ([exercise], nil) }
        let lifts = exercise.supersetLifts
        let rest = exercise.supersetRestSeconds
        for lift in lifts { Self.clearSuperset(lift) }
        commit(workout)
        return (lifts, rest)
    }

    /// Takes one lift out of its superset; it follows the superset on its
    /// own. With two lifts that ungroups.
    public func takeOutOfSuperset(_ exercise: WorkoutExercise) {
        guard exercise.superset != nil, let workout = exercise.workout else { return }
        let others = exercise.supersetLifts.filter { $0.id != exercise.id }
        Self.clearSuperset(exercise)
        var order = workout.orderedExercises.filter { $0.id != exercise.id }
        let end = others.last.flatMap { last in order.firstIndex { $0.id == last.id } } ?? order.count - 1
        order.insert(exercise, at: min(end + 1, order.count))
        tidySupersets(order)
        commit(workout)
    }

    /// Moves a lift earlier (`-1`) or later (`+1`) inside its superset:
    /// "Do it first" and "Do it second". The letters follow the new order.
    public func moveInSuperset(_ exercise: WorkoutExercise, by offset: Int) {
        guard exercise.superset != nil, let workout = exercise.workout else { return }
        var lifts = exercise.supersetLifts
        guard let from = lifts.firstIndex(where: { $0.id == exercise.id }) else { return }
        let to = from + (offset < 0 ? -1 : 1)
        guard lifts.indices.contains(to) else { return }
        lifts.swapAt(from, to)
        let ids = Set(lifts.map(\.id))
        let order = workout.orderedExercises
        let before = Array(order.prefix { !ids.contains($0.id) })
        let beforeIDs = Set(before.map(\.id))
        let after = order.filter { !ids.contains($0.id) && !beforeIDs.contains($0.id) }
        renumber(before + lifts + after)
        commit(workout)
    }

    /// Drag and drop: puts a lift, or its whole superset, just before
    /// `target` (nil: at the end). A lift dragged out of its superset leaves
    /// it; dropped on a lift of its own superset it changes place inside it.
    /// Nothing ever lands inside another superset.
    public func place(_ exercise: WorkoutExercise, before target: WorkoutExercise?, wholeSuperset: Bool) {
        guard let workout = exercise.workout else { return }
        let moving = wholeSuperset ? exercise.supersetLifts : [exercise]
        let ids = Set(moving.map(\.id))
        if let target, ids.contains(target.id) { return }
        // A HIIT workout's move stays in its rounds wherever it is dropped.
        let sameSuperset =
            !wholeSuperset && exercise.superset != nil
            && (target?.superset == exercise.superset || exercise.isCircuit)
        if !wholeSuperset, !sameSuperset { Self.clearSuperset(exercise) }
        var order = workout.orderedExercises.filter { !ids.contains($0.id) }
        let anchor = sameSuperset ? target : target.map { $0.supersetLifts.first ?? $0 }
        let index = anchor.flatMap { anchor in order.firstIndex { $0.id == anchor.id } } ?? order.count
        order.insert(contentsOf: moving, at: index)
        tidySupersets(order)
        commit(workout)
    }

    /// One more set for every lift of the superset, copied from each one's last.
    public func addRound(_ exercise: WorkoutExercise) {
        guard let workout = exercise.workout else { return }
        for lift in exercise.supersetLifts { appendSet(to: lift) }
        commit(workout)
    }

    /// Takes the last set still to do off every lift of the superset. Logged
    /// sets stay.
    public func removeLastRound(_ exercise: WorkoutExercise) {
        guard let workout = exercise.workout else { return }
        for lift in exercise.supersetLifts {
            if let last = lift.orderedSets.last(where: { !$0.isLogged && $0.type.isWork }) {
                context.delete(last)
            }
        }
        commit(workout)
    }

    /// True when some lift of the superset has a set left to take off.
    public static func canRemoveRound(_ exercise: WorkoutExercise) -> Bool {
        exercise.supersetLifts.contains { lift in lift.sets.contains { !$0.isLogged && $0.type.isWork } }
    }

    /// Takes every lift of the superset out of the workout.
    public func removeSuperset(_ exercise: WorkoutExercise) {
        guard let workout = exercise.workout else { return }
        let lifts = exercise.supersetLifts
        let ids = Set(lifts.map(\.id))
        let order = workout.orderedExercises.filter { !ids.contains($0.id) }
        for lift in lifts { context.delete(lift) }
        renumber(order)
        commit(workout)
    }

    /// The rest after each round; nil goes back to the last lift's usual rest.
    public func setSupersetRest(_ exercise: WorkoutExercise, seconds: Int?) {
        guard let workout = exercise.workout else { return }
        for lift in exercise.supersetLifts { lift.supersetRestSeconds = seconds }
        commit(workout)
    }

    /// Numbers the lifts in `order`, gathers each superset's lifts next to
    /// its first one, and frees a lift left alone in a superset.
    func tidySupersets(_ order: [WorkoutExercise]) {
        var result: [WorkoutExercise] = []
        for lift in order {
            if let letter = lift.superset, let last = result.lastIndex(where: { $0.superset == letter }) {
                result.insert(lift, at: last + 1)
            } else {
                result.append(lift)
            }
        }
        var counts: [String: Int] = [:]
        for letter in result.compactMap(\.superset) { counts[letter, default: 0] += 1 }
        for lift in result where lift.superset.map({ counts[$0, default: 0] < 2 }) ?? false {
            // The one move left of a HIIT workout still goes in rounds, with its rests.
            if lift.isCircuit { lift.superset = nil } else { Self.clearSuperset(lift) }
        }
        renumber(result)
    }

    /// The first letter no superset in the workout uses: "A", then "B".
    static func nextLetter(in workout: Workout) -> String {
        let used = Set(workout.exercises.compactMap(\.superset))
        return SupersetOrder.letters.first { !used.contains($0) } ?? "Z"
    }

    private static func clearSuperset(_ lift: WorkoutExercise) {
        lift.superset = nil
        lift.supersetRestSeconds = nil
        lift.circuitRestSeconds = nil
    }
}

extension Workout {
    /// The lifts in the order they're done, a superset's lifts together: one
    /// block per superset, one per lift on its own.
    public var blocks: [[WorkoutExercise]] {
        var blocks: [[WorkoutExercise]] = []
        for exercise in orderedExercises {
            if let letter = exercise.superset, let last = blocks.last?.last, last.superset == letter {
                blocks[blocks.count - 1].append(exercise)
            } else {
                blocks.append([exercise])
            }
        }
        return blocks
    }
}

extension WorkoutExercise {
    /// The lifts of its superset in order, itself included; just itself on its own.
    public var supersetLifts: [WorkoutExercise] {
        guard superset != nil, let workout else { return [self] }
        return workout.blocks.first { block in block.contains { $0.id == id } } ?? [self]
    }

    /// "A", "B": its place in its superset, as the card shows it; nil on its own
    /// and on a HIIT workout's move, whose rounds are counted instead.
    public var supersetPlace: String? {
        guard superset != nil, !isCircuit else { return nil }
        let lifts = supersetLifts
        guard lifts.count > 1, let index = lifts.firstIndex(where: { $0.id == id }) else { return nil }
        return SupersetOrder.letters[min(index, SupersetOrder.letters.count - 1)]
    }
}

/// The order a superset's sets are done in: every lift's warm-ups first, then
/// the working sets in rounds, A1, B1, A2, B2.
public enum SupersetOrder {
    /// "A" to "Z".
    public static let letters = (65...90).compactMap { code in UnicodeScalar(code).map { String(Character($0)) } }

    /// The sets of one block, in the order they're done.
    public static func sets(of lifts: [WorkoutExercise]) -> [WorkoutSet] {
        guard lifts.count > 1 else { return lifts.first?.orderedSets ?? [] }
        let sets = lifts.map(\.orderedSets)
        let warmups = sets.flatMap { $0.filter { $0.type == .warmup } }
        let working = sets.map { $0.filter { $0.type.isWork } }
        let rounds = working.map(\.count).max() ?? 0
        let interleaved = (0..<rounds).flatMap { round in working.compactMap { round < $0.count ? $0[round] : nil } }
        return warmups + interleaved
    }

    /// The round a working set is in, counting from 0; nil for a warm-up.
    public static func round(of set: WorkoutSet) -> Int? {
        guard set.type != .warmup, let lift = set.exercise else { return nil }
        return lift.orderedSets.filter { $0.type.isWork }.firstIndex { $0.id == set.id }
    }

    /// True when another lift of the superset still has its set of this
    /// round to do, so the next set follows with no rest.
    public static func roundContinues(after set: WorkoutSet) -> Bool {
        guard let lift = set.exercise, lift.superset != nil, let round = round(of: set) else { return false }
        return lift.supersetLifts.contains { other in
            guard other.id != lift.id else { return false }
            let working = other.orderedSets.filter { $0.type.isWork }
            return round < working.count && !working[round].isLogged
        }
    }
}
