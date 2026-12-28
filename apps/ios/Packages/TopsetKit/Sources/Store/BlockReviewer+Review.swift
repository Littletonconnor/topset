import Contracts
import Foundation
import SwiftData
import Training

/// The block review's input, read from the program that is ending and the
/// lifter's own logged sets.
extension BlockReviewer {
    /// The next block for a program ending now, from its plan and every lift's sessions.
    func nextBlock(for program: Program, plan: ProgramSpec, before date: Date) -> NextBlock {
        let chain = sameName(as: program)
        let histories = histories(of: Set(plan.days.flatMap(\.prescriptions).map(\.exerciseID)), before: date)
        let slots = plan.days.flatMap { day in
            day.prescriptions.compactMap {
                reviewSlot($0, day: day, chain: chain, history: histories[$0.exerciseID] ?? [])
            }
        }
        let weekly = Dictionary(
            PlanVolume.weekly(plan.days) { Catalog.exercise($0)?.input }.map { ($0.group, $0.sets) },
            uniquingKeysWith: +)
        let weeks =
            plan.weeks > BlockPurpose.testWeeks
            ? plan.weeks
            : chain.compactMap { $0.current?.plan.weeks }.first { $0 > BlockPurpose.testWeeks }
                ?? BlockChoices.defaultWeeks
        let input = BlockReviewInput(
            goal: Self.trainingGoal(program.goal),
            experience: lifter()?.experience ?? .intermediate,
            finished: .init(purpose: Self.purpose(of: plan), start: program.startedOn), weeks: weeks, slots: slots,
            weeklySets: weekly)
        return NextBlock.review(input)
    }

    /// One slot as the review reads it; nil for a lift outside the catalog, or one whose
    /// sets each have their own weight, which a new range would flatten.
    func reviewSlot(_ slot: Prescription, day: ProgramDay, chain: [Program], history: [Exposure])
        -> ReviewSlot?
    {
        guard !slot.isSetBySet, let exercise = Catalog.exercise(slot.exerciseID) else { return nil }
        // Blocks in a row at this rep range, newest first, the one ending now included.
        let blocks = chain.prefix { $0.current?.plan.prescription(slot.slotKey)?.reps == slot.reps }.count
        return ReviewSlot(
            dayKey: day.dayKey, slotKey: slot.slotKey, exerciseId: slot.exerciseID, sets: slot.sets,
            reps: slot.reps.map(Self.bounds), rpe: slot.rpe.map(Self.bounds),
            scheme: slot.scheme == .topBackoff ? .topBackoff : .straight,
            group: exercise.primaryMuscles.lazy.compactMap { Muscle(rawValue: $0)?.group }.first,
            mechanic: exercise.mechanic,
            exercise: .init(loadingType: exercise.loadingType, tracking: exercise.tracking), history: history,
            blocksAtRange: max(1, blocks))
    }

    /// Each lift's sessions before a date, newest first, at most `reviewSessions` each, from
    /// one read of the last `historyDays`: one fetch for the whole program, not one per lift.
    func histories(of ids: Set<String>, before date: Date) -> [String: [Exposure]] {
        let since = date.addingTimeInterval(-Double(Self.historyDays) * 86_400)
        let window = DateInterval(start: since, end: max(since, date))
        var descriptor = WorkoutQuery.completed(in: window)
        descriptor.relationshipKeyPathsForPrefetching = [\.exercises]
        let workouts = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        // Every set in the window in one read, grouped by exercise: walking each
        // exercise's `sets` reads the store once per exercise.
        var sets: [PersistentIdentifier: [WorkoutSet]] = [:]
        for set in Diagnostics.attempt({ try context.fetch(WorkoutQuery.sets(in: window)) }) ?? [] where set.isLogged {
            guard let exercise = set.exercise?.persistentModelID else { continue }
            sets[exercise, default: []].append(set)
        }
        var histories: [String: [Exposure]] = [:]
        for workout in workouts {
            for exercise in workout.exercises where ids.contains(exercise.exerciseID) {
                guard histories[exercise.exerciseID, default: []].count < Self.reviewSessions else { continue }
                histories[exercise.exerciseID, default: []].append(
                    Exposure(
                        localDate: workout.localDate, sets: (sets[exercise.persistentModelID] ?? []).counted,
                        deload: workout.deload))
            }
        }
        return histories
    }

    func lifter() -> Athlete? {
        var descriptor = FetchDescriptor<Athlete>(sortBy: [SortDescriptor(\.createdAt)])
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    /// Programs of the same name, newest first: this one and the blocks before it.
    func sameName(as program: Program) -> [Program] {
        let name = program.name
        let created = program.createdAt
        let descriptor = FetchDescriptor<Program>(
            predicate: #Predicate { $0.name == name && $0.createdAt <= created },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        let programs = Diagnostics.attempt { try context.fetch(descriptor) } ?? [program]
        // The phases accepted with it that come after it haven't run.
        let ahead = Set(context.laterPhases(of: program).map(\.id))
        return programs.filter { !ahead.contains($0.id) }
    }

    /// What the ending block was: one week is a test, a heavy block keeps its main lifts at 6 reps or fewer.
    static func purpose(of plan: ProgramSpec) -> BlockPurpose {
        if plan.weeks <= BlockPurpose.testWeeks { return .test }
        let main = plan.days.flatMap(\.prescriptions).filter { Catalog.exercise($0.exerciseID)?.mechanic == .compound }
        let heavy = !main.isEmpty && main.allSatisfy { ($0.reps?.max ?? .infinity) <= BlockPurpose.heavy.plan.reps.max }
        return heavy ? .heavy : .build
    }

    static func trainingGoal(_ goal: Goal) -> TrainingGoal {
        switch goal {
        case .strength: .strength
        case .muscle: .muscle
        case .general: .both
        }
    }

    private static func bounds(_ range: WireRange) -> Bounds {
        Bounds(min: range.min, max: range.max)
    }
}
