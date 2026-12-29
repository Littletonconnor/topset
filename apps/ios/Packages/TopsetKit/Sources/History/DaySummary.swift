import Foundation
import Store
import Training

/// What History's day sheet shows: every exercise done that day once, with
/// each workout's sets as one line per weight, and a quiet line naming the
/// workouts.
/// Plain values, so it is tested without a database.
struct DaySummary {
    /// One workout, as the summary reads it.
    struct Entry {
        struct Exercise {
            let exerciseID: String
            let name: String
            /// Logged sets, warm-ups included, in order.
            let sets: [SetInput]
            /// The superset's letter, shared by the lifts done in turn; nil on its own.
            var superset: String?
        }

        let workoutID: String
        let name: String
        let startedAt: Date
        let exercises: [Exercise]
    }

    /// One workout's sets of an exercise.
    struct Line: Identifiable {
        /// The workout's id.
        let id: String
        /// Shown only when the exercise was done in more than one workout that day.
        let startedAt: Date?
        /// The sets as one line per weight, RPE under it.
        let line: SetLine
        /// Logged sets, warm-ups included, to compare with the lift's session before.
        let sets: [SetInput]
    }

    struct Lift: Identifiable {
        /// The exercise's catalog id.
        let id: String
        let name: String
        let lines: [Line]
        /// The names of the lifts it was done in turn with, in order.
        var supersetWith: [String] = []
        /// "Superset with Dip", worked out once here so the row only reads it.
        var supersetText: String?
    }

    let lifts: [Lift]
    /// "Upper", or "Squat, twice".
    let title: String
    /// "11 sets"; nil for cardio alone, which is not counted in sets.
    let sets: String?

    init(_ entries: [Entry]) {
        let entries = entries.sorted { $0.startedAt < $1.startedAt }
        var order: [String] = []
        var names: [String: String] = [:]
        var sets: [String: [(workout: Entry, sets: [SetInput])]] = [:]
        var partners: [String: [String]] = [:]
        for entry in entries {
            for exercise in entry.exercises where !exercise.sets.isEmpty {
                if sets[exercise.exerciseID] == nil {
                    order.append(exercise.exerciseID)
                    names[exercise.exerciseID] = exercise.name
                }
                sets[exercise.exerciseID, default: []].append((entry, exercise.sets))
                for name in Self.partners(of: exercise, in: entry)
                where !(partners[exercise.exerciseID] ?? []).contains(name) {
                    partners[exercise.exerciseID, default: []].append(name)
                }
            }
        }
        lifts = order.map { id in
            let done = sets[id] ?? []
            let measured = Self.measuredColumns(id, sets: done.flatMap(\.sets))
            let lines = done.map { workout, sets in
                Line(
                    id: workout.workoutID, startedAt: done.count > 1 ? workout.startedAt : nil,
                    line: SetLine(sets, columns: measured), sets: sets)
            }
            let paired = partners[id] ?? []
            return Lift(
                id: id, name: names[id] ?? id, lines: lines, supersetWith: paired,
                supersetText: paired.isEmpty ? nil : "Superset with \(paired.formatted(.list(type: .and)))")
        }
        let exercises = entries.flatMap(\.exercises)
        let isCardio = !exercises.isEmpty && exercises.allSatisfy { CardioExercises.isCardio($0.exerciseID) }
        let working = exercises.flatMap(\.sets).filter { $0.type.isWork }.count
        title = Self.names(entries.map(\.name)) ?? ""
        self.sets =
            isCardio ? nil : working == 1 ? String(localized: "1 set") : String(localized: "\(working) sets")
    }

    /// The other logged lifts in an exercise's superset in one workout.
    static func partners(of exercise: Entry.Exercise, in entry: Entry) -> [String] {
        guard let letter = exercise.superset else { return [] }
        return entry.exercises.filter {
            $0.superset == letter && $0.exerciseID != exercise.exerciseID && !$0.sets.isEmpty
        }.map(\.name)
    }

    /// The columns of a hold, carry, piece of cardio or assisted lift, whose
    /// sets read "0:45", "70 × 40 yd", "500 m in 1:58" or "−40 × 8"; nil
    /// for a lift in weight and reps.
    nonisolated static func measuredColumns(_ exerciseID: String, sets: [SetInput]) -> SetColumns? {
        guard let exercise = Catalog.exercise(exerciseID),
            exercise.tracking.isMeasured || exercise.tracking == .assistedReps
        else { return nil }
        return exercise.columns(of: sets)
    }

    /// "Squat", "Squat · Upper", "Squat, twice", "Squat, 3 times".
    static func names(_ names: [String]) -> String? {
        var unique: [String] = []
        for name in names where !unique.contains(name) { unique.append(name) }
        guard unique.count == 1, let name = unique.first, names.count > 1 else {
            return unique.isEmpty ? nil : unique.joined(separator: " · ")
        }
        return names.count == 2 ? "\(name), twice" : "\(name), \(names.count) times"
    }

    /// The heaviest working set with a load, and the most reps at that load.
    nonisolated static func top(_ sets: [SetInput]) -> SetInput? {
        sets.filter { $0.type.isWork && ($0.loadLb ?? 0) > 0 && ($0.reps ?? 0) > 0 }.max { lhs, rhs in
            lhs.loadLb == rhs.loadLb ? (lhs.reps ?? 0) < (rhs.reps ?? 0) : (lhs.loadLb ?? 0) < (rhs.loadLb ?? 0)
        }
    }

    /// An assisted lift's top set: the working set with the least help, none
    /// at all included, and the most reps at that help.
    nonisolated static func leastHelp(_ sets: [SetInput]) -> SetInput? {
        sets.filter { $0.type.isWork && ($0.reps ?? 0) > 0 }.max { lhs, rhs in
            let help = lhs.loadLb ?? 0
            let other = rhs.loadLb ?? 0
            return help == other ? (lhs.reps ?? 0) < (rhs.reps ?? 0) : help > other
        }
    }
}

extension DaySummary.Entry {
    init(_ workout: Workout) {
        self.init(
            workoutID: workout.id, name: workout.name, startedAt: workout.startedAt,
            exercises: workout.orderedExercises.map { exercise in
                Exercise(
                    exerciseID: exercise.exerciseID, name: exercise.name,
                    sets: exercise.orderedSets.filter(\.isLogged).map(\.input), superset: exercise.superset)
            })
    }
}
