import Foundation
import SwiftData
import Training

extension HistoryImporter {
    /// Where one imported name goes.
    enum NameChoice: Equatable, Sendable {
        /// A known exercise, matched for sure or answered by the lifter.
        case exercise(CatalogExercise)
        /// A likely exercise to confirm; imported as the guess if left alone.
        case check(CatalogExercise?)
        /// Nothing close, or the lifter said so: a new exercise of their own.
        case own
    }

    /// What planning reads from the database, taken on the main actor in one
    /// go so the matching and comparing can run off it.
    public struct Snapshot: Sendable {
        let known: [CatalogExercise]
        let existing: [Existing]
        /// The lifter's saved answers, per app.
        let saved: [HistoryFile.Source: [String: String]]
    }

    /// The database's part of planning an import.
    public func snapshot() -> Snapshot {
        let saved = HistoryFile.Source.allCases.map { ($0, ImportAnswers(source: $0, defaults: defaults).all) }
        return Snapshot(
            known: knownExercises, existing: existingWorkouts(),
            saved: Dictionary(saved, uniquingKeysWith: { first, _ in first }))
    }

    /// What an import will write, worked out before anything is.
    struct Plan: Sendable {
        /// The workouts to add, with loads as Topset stores them.
        var fresh: [HistoryFile.Workout]
        /// Workouts left out because the phone already has them.
        var duplicates: Int
        /// Each name's choice, by its normalized form.
        var names: [String: NameChoice]
        /// Exercises of the lifter's own made while writing, one per name.
        var made: [String: CatalogExercise] = [:]

        /// The exercise a name imports as, or nil for a new one of the lifter's own.
        func exercise(for item: HistoryFile.Exercise) -> CatalogExercise? {
            switch names[ExerciseMatch.normalized(item.name)] {
            case .exercise(let known): known
            case .check(let guess): guess
            case .own, nil: nil
            }
        }
    }

    /// Resolves names (the lifter's answers this time, then saved ones, then
    /// the matcher), halves two-dumbbell loads, and drops duplicates.
    /// Pure, so it runs off the main actor.
    nonisolated static func makePlan(_ file: HistoryFile, resolutions: [String: String], snapshot: Snapshot) -> Plan {
        let known = snapshot.known
        let byID = Dictionary(known.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let saved = snapshot.saved[file.source] ?? [:]
        let given = Dictionary(
            resolutions.map { (ExerciseMatch.normalized($0.key), $0.value) }, uniquingKeysWith: { _, last in last })
        let match = ExerciseMatch(known)
        var names: [String: NameChoice] = [:]
        for item in file.workouts.flatMap(\.exercises) {
            let key = ExerciseMatch.normalized(item.name)
            guard names[key] == nil else { continue }
            if let id = item.exerciseID, let exercise = byID[id] ?? Catalog.exercise(id) {
                names[key] = .exercise(exercise)
            } else if let answer = given[key] ?? saved[key] {
                names[key] = byID[answer].map(NameChoice.exercise) ?? .own
            } else {
                let result = match.classify(item.name)
                switch result.band {
                case .sure: names[key] = result.exercise.map(NameChoice.exercise) ?? .own
                case .possible: names[key] = .check(result.exercise)
                case .none: names[key] = .own
                }
            }
        }
        var plan = Plan(fresh: [], duplicates: 0, names: names)
        let workouts = file.source == .macroFactor ? file.workouts.map { Self.halved($0, plan: plan) } : file.workouts
        for workout in workouts {
            if snapshot.existing.contains(where: { Self.isDuplicate(workout, of: $0, plan: plan) }) {
                plan.duplicates += 1
            } else {
                plan.fresh.append(workout)
            }
        }
        return plan
    }

    /// MacroFactor logs both dumbbells together; Topset logs one dumbbell's weight.
    nonisolated static func halved(_ workout: HistoryFile.Workout, plan: Plan) -> HistoryFile.Workout {
        var out = workout
        for index in out.exercises.indices {
            guard let exercise = plan.exercise(for: out.exercises[index]),
                exercise.equipment.contains("dumbbell"), exercise.laterality == .bilateral
            else { continue }
            for set in out.exercises[index].sets.indices {
                out.exercises[index].sets[set].loadLb = out.exercises[index].sets[set].loadLb.map {
                    ($0 / 2 * 10).rounded() / 10
                }
            }
        }
        return out
    }
}

extension HistoryImporter {
    /// The closest exercises to an imported name, best first, for "Which exercise?".
    public func candidates(for name: String) -> [CatalogExercise] {
        ExerciseMatch(knownExercises).candidates(for: name)
    }

    /// The catalog and the lifter's own exercises, to search when changing a guess.
    public var exercises: [CatalogExercise] { knownExercises }
}
