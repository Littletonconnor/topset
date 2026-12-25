import Foundation
import HistoryFiles
import SwiftData
import Training

extension HistoryImporter {
    /// Where one imported name goes.
    enum NameChoice: Equatable, Sendable {
        /// A known exercise, matched for sure or answered by the lifter before.
        case exercise(CatalogExercise)
        /// A likely exercise: imported as the guess, and listed under Names to check.
        case check(CatalogExercise?)
        /// Nothing close: a new exercise of their own, listed too.
        case new
        /// The lifter said before that it's one of their own: made without asking.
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
            case .new, .own, nil: nil
            }
        }

        /// Whether a name goes under Names to check: the lifter has never settled it.
        func isUnsure(_ item: HistoryFile.Exercise) -> Bool {
            switch names[ExerciseMatch.normalized(item.name)] {
            case .check, .new: true
            case .exercise, .own, nil: false
            }
        }
    }

    /// Resolves names (the lifter's saved answers, then the matcher), halves two-dumbbell loads, and drops duplicates.
    /// Pure, so it runs off the main actor.
    nonisolated static func makePlan(_ file: HistoryFile, snapshot: Snapshot) -> Plan {
        let known = snapshot.known
        let byID = Dictionary(known.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let saved = snapshot.saved[file.source] ?? [:]
        let match = ExerciseMatch(known)
        var names: [String: NameChoice] = [:]
        for item in file.workouts.flatMap(\.exercises) {
            let key = ExerciseMatch.normalized(item.name)
            guard names[key] == nil else { continue }
            if let id = item.exerciseID, let exercise = byID[id] ?? Catalog.exercise(id) {
                names[key] = .exercise(exercise)
            } else if let answer = saved[key] {
                names[key] = byID[answer].map(NameChoice.exercise) ?? .own
            } else {
                let result = match.classify(item.name)
                switch result.band {
                case .sure: names[key] = result.exercise.map(NameChoice.exercise) ?? .new
                case .possible: names[key] = .check(result.exercise)
                case .none: names[key] = .new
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
            guard let exercise = plan.exercise(for: out.exercises[index]), exercise.usesTwoDumbbells else { continue }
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

extension CatalogExercise {
    /// A lift with a dumbbell in each hand, which MacroFactor logs as one weight.
    var usesTwoDumbbells: Bool { equipment.contains("dumbbell") && laterality == .bilateral }
}
