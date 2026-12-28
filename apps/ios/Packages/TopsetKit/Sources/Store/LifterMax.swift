import Contracts
import Foundation
import SwiftData
import Training

/// The most the lifter could lift once on a normal day, for programs written
/// in percents: worked out from the best set of the last 90 days, and stepped
/// up from there.
public enum LifterMax {
    static let days = 90.0

    /// What a max is rounded down to: 5 lb, or 2.5 kg.
    public static func round(_ unit: WeightUnit = .current) -> Double {
        unit.toPounds(unit == .pounds ? 5 : 2.5)
    }

    /// How far a max steps up: 10 lb (5 kg) for squats and deadlifts, 5 lb (2.5 kg) for the rest.
    static func size(_ exercise: CatalogExercise, unit: WeightUnit = .current) -> MaxStep.Size {
        let isBig = exercise.mechanic == .compound && ["squat", "hinge"].contains(exercise.movementPattern)
        return MaxStep.Size(up: round(unit) * (isBig ? 2 : 1), round: round(unit))
    }

    /// What a max goes up to once every rep of its weeks is made.
    public static func next(after maxLb: Double, for exercise: CatalogExercise) -> Double {
        maxLb + size(exercise).up
    }

    /// From the best set of the last 90 days, rounded down; nil with none that says.
    public static func recent(_ exerciseID: String, before date: Date = .now, in context: ModelContext) -> Double? {
        guard let traits = Catalog.exercise(exerciseID)?.traits else { return nil }
        let since = date.addingTimeInterval(-days * 86_400)
        let best = ExerciseStatsQuery.exposures(of: exerciseID, before: date, in: context)
            .filter { ($0.workout?.startedAt ?? .distantPast) >= since }
            .compactMap {
                E1RM.best(
                    $0.orderedSets.filter(\.isLogged).counted, tracking: traits.tracking,
                    loadingType: traits.loadingType)?.e1rmLb
            }
            .max()
        return best.map { MaxStep.down($0, to: round()) }.flatMap { $0 > 0 ? $0 : nil }
    }
}

extension ProgramSpec {
    /// The plan with every max it is missing worked out from the lifter's own sets, where there are some.
    func fillingMaxes(before date: Date, in context: ModelContext) -> ProgramSpec {
        let missing = Set(
            days.flatMap(\.prescriptions).filter { $0.target.percent.map { $0.maxLb == nil } ?? false }
                .map(\.exerciseID))
        // A lift added to a second day takes the max it has on the first.
        return missing.reduce(self) { plan, lift in
            (maxLb(of: lift) ?? LifterMax.recent(lift, before: date, in: context))
                .map { plan.settingMax($0, of: lift) } ?? plan
        }
    }

    /// The same, read on a context of its own off the main actor.
    @concurrent
    public func fillingMaxes(in container: ModelContainer, at date: Date = .now) async -> ProgramSpec {
        fillingMaxes(before: date, in: ModelContext(container))
    }
}

extension ProgramBook {
    /// A plan about to start, at the maxes the lifter's own log knows.
    func fillingMaxes(_ plan: ProgramSpec, at date: Date = .now) -> ProgramSpec {
        plan.fillingMaxes(before: date, in: context)
    }

    /// Changes one lift's max, from the next workout on.
    public func setMax(_ maxLb: Double, of exerciseID: String, in program: Program, at date: Date = .now) {
        guard let plan = program.current?.plan else { return }
        let words = MaxText.moved(exerciseID, from: plan.maxLb(of: exerciseID), to: maxLb)
        writeVersion(
            VersionDraft(plan: plan.settingMax(maxLb, of: exerciseID), summary: words), to: program, by: .you, at: date)
        Diagnostics.note("lift max set", area: "programs")
    }

    /// After a first workout of a lift with no history: its sets give the max the rest of the program runs on.
    func fillMaxes(after workout: Workout, at date: Date) {
        guard let program = activeProgram(), program.id == workout.programID, let plan = program.current?.plan else {
            return
        }
        let missing = plan.percentLifts.filter { plan.maxLb(of: $0) == nil }
        guard !missing.isEmpty else { return }
        let filled = plan.fillingMaxes(before: date.addingTimeInterval(1), in: context)
        let words = missing.compactMap { lift in
            filled.maxLb(of: lift).map { MaxText.moved(lift, from: nil, to: $0) }
        }
        guard !words.isEmpty else { return }
        writeVersion(
            VersionDraft(plan: filled, summary: words.joined(separator: ", ")), to: program, by: .you, at: date)
        Diagnostics.note("lift maxes found", area: "programs", ["lifts": .int(words.count)])
    }
}
