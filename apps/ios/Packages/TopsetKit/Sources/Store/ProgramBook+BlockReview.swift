import Contracts
import Foundation
import SwiftData
import Training

/// What the block check-in reads: the block review in Training, fed from the
/// program that is ending and the lifter's own logged sets, and its answer
/// turned into the check-in's rows and the next block's edits.
extension ProgramBook {
    /// Sessions read per lift: a long block's sessions and the stall lookback before it.
    static let reviewSessions = 30

    /// The next block for a program ending now, from its plan and every lift's sessions.
    func nextBlock(for program: Program, plan: ProgramSpec, before date: Date) -> NextBlock {
        let chain = sameName(as: program)
        let slots = plan.days.flatMap { day in
            day.prescriptions.compactMap { reviewSlot($0, day: day, chain: chain, before: date) }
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
            experience: Profile(context: context).current()?.experience ?? .intermediate,
            finished: .init(purpose: Self.purpose(of: plan), start: program.startedOn), weeks: weeks, slots: slots,
            weeklySets: weekly)
        return NextBlock.review(input)
    }

    /// One slot as the review reads it; nil for a lift outside the catalog.
    private func reviewSlot(_ slot: Prescription, day: ProgramDay, chain: [Program], before date: Date)
        -> ReviewSlot?
    {
        guard let exercise = Catalog.exercise(slot.exerciseID) else { return nil }
        let history = ExerciseStatsQuery.exposures(
            of: slot.exerciseID, before: date, in: context, limit: Self.reviewSessions
        ).map(\.exposure)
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

    /// Programs of the same name, newest first: this one and the blocks before it.
    private func sameName(as program: Program) -> [Program] {
        let name = program.name
        let created = program.createdAt
        let descriptor = FetchDescriptor<Program>(
            predicate: #Predicate { $0.name == name && $0.createdAt <= created },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        return (try? context.fetch(descriptor)) ?? [program]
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

extension BlockCheckIn {
    /// The check-in's rows from the block review, named for the lifter, and
    /// the next block's purpose, length and the groups that keep their sets.
    init(_ next: NextBlock, program: Program, plan: ProgramSpec, block: Int, endsOn: Date, startsOn: Date) {
        let changes = next.changes.map { change in
            Change(
                id: change.id, kind: Self.kind(change.kind, plan: plan), reason: change.reason,
                edits: change.edits.map(Self.op))
        }
        let weekEdits = Self.weekEdits(next.weeks, plan: plan)
        let lighter =
            weekEdits.isEmpty
            ? plan.deload?.weeks.contains(next.weeks) ?? false : next.weeks >= ProgramBook.checkInWeeks
        self.init(
            programID: program.id, block: block, weeks: next.weeks, purpose: next.purpose.name,
            lighterLastWeek: lighter, endsOn: endsOn, startsOn: startsOn, changes: changes,
            kept: next.kept.map(PlanReview.name))
        self.weekEdits = weekEdits
    }

    private static func kind(_ kind: NextBlock.Change.Kind, plan: ProgramSpec) -> Change.Kind {
        switch kind {
        case .sets(let group, let from, let to):
            return .sets(group: PlanReview.name(group), from: Int(from.rounded()), to: Int(to.rounded()))
        case .reps(let slotKey, let from, let to):
            let name = plan.prescription(slotKey).map { Catalog.name($0.exerciseID) } ?? slotKey
            return .reps(exercise: name, from: from.map(wire), to: wire(to))
        case .swap(_, let fromID, let toID, _):
            return .swap(from: Catalog.name(fromID), to: toID.map(Catalog.name))
        }
    }

    /// A review edit as the program's own edit; a field the review leaves out stays as it was.
    static func op(_ edit: NextBlock.Edit) -> ChangeOp {
        switch edit {
        case .swapExercise(let slotKey, let exerciseID):
            return .swapExercise(slotKey: slotKey, exerciseID: exerciseID, with: nil)
        case .updatePrescription(let slotKey, let sets, let reps, let rpe):
            var patch = PrescriptionPatch(sets: sets)
            if let reps { patch.reps = .some(wire(reps)) }
            if let rpe { patch.rpe = .some(wire(rpe)) }
            return .updatePrescription(slotKey: slotKey, set: patch)
        }
    }

    /// The next block's length, when it differs: a one-week test has no deload, a block after one gets its own back.
    private static func weekEdits(_ weeks: Int, plan: ProgramSpec) -> [ChangeOp] {
        guard weeks != plan.weeks else { return [] }
        let deload = weeks >= ProgramBook.checkInWeeks ? PlanDeload(weeks: [weeks]) : nil
        return [.setWeeks(weeks), .setDeload(deload)]
    }

    private static func wire(_ bounds: Bounds) -> WireRange {
        WireRange(min: bounds.min, max: bounds.max)
    }
}
