import Contracts
import Foundation
import SwiftData
import Training

/// Works out the block check-in on any context, so Home can do it off the
/// main actor: whether one is due, and the block review in Training fed from
/// the program that is ending and the lifter's own logged sets. Reads only;
/// answering and starting the next block are `ProgramBook`'s.
public struct BlockReviewer {
    /// Blocks shorter than this end without a check-in.
    public static let checkInWeeks = 3
    /// Sessions read per lift: a long block's sessions and the stall lookback before it.
    static let reviewSessions = 30
    /// How far back those sessions are read: a long block and the stall lookback before it.
    static let historyDays = 26 * 7
    /// When the lifter last answered a check-in, so Home can drop its card.
    public static let answeredAtKey = "blockCheckIn.answeredAt"

    let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    /// The check-in to offer now, worked out on a context of its own off the main actor.
    @concurrent
    public static func offer(in container: ModelContainer, at date: Date) async -> BlockCheckIn? {
        BlockReviewer(context: ModelContext(container)).offer(at: date)
    }

    /// The check-in to offer now: the active program is in its last week, runs
    /// at least three weeks or follows an earlier block, and the lifter hasn't
    /// answered it yet.
    public func offer(
        at date: Date = .now, defaults: UserDefaults = .standard, calendar: Calendar = .current
    ) -> BlockCheckIn? {
        // The cheap tests first: most weeks are not a block's last.
        guard let program = activeProgram(), let schedule = program.calendar, schedule.hasStarted(now: date),
            !schedule.isStopped(on: date), schedule.week(of: date) == schedule.weeks,
            defaults.stringArray(forKey: Self.answerKey(program.id, endsOn: schedule.lastDate(week: schedule.weeks)))
                == nil
        else { return nil }
        return checkIn(for: program, at: date, calendar: calendar)
    }

    /// The check-in for a program, answered or not: nil for a block too short for one.
    func checkIn(for program: Program, at date: Date = .now, calendar: Calendar) -> BlockCheckIn? {
        guard let plan = program.current?.plan, let schedule = program.calendar else { return nil }
        let block = blockNumber(of: program)
        // A one-week test block in a run of blocks has its check-in too.
        guard plan.weeks >= Self.checkInWeeks || block > 1 else { return nil }
        let ends = schedule.lastDate(week: schedule.weeks)
        let starts = calendar.date(byAdding: .day, value: 1, to: ends) ?? ends
        let next = nextBlock(for: program, plan: plan, before: min(date, starts))
        return BlockCheckIn(next, program: program, plan: plan, block: block, endsOn: ends, startsOn: starts)
    }

    /// 1 for a lifter's first run of a program; 2 once a block of the same name ran before it.
    func blockNumber(of program: Program) -> Int {
        let name = program.name
        let created = program.createdAt
        let descriptor = FetchDescriptor<Program>(
            predicate: #Predicate { $0.name == name && $0.createdAt <= created })
        return max(1, (try? context.fetchCount(descriptor)) ?? 1)
    }

    /// The lifter's answer: the changes switched off, or nil before they answer.
    static func answer(for checkIn: BlockCheckIn, defaults: UserDefaults) -> [String]? {
        defaults.stringArray(forKey: answerKey(checkIn.programID, endsOn: checkIn.endsOn))
    }

    static func answerKey(_ programID: String, endsOn: Date) -> String {
        "blockCheckIn.\(programID).\(LocalDate.string(for: endsOn))"
    }

    private func activeProgram() -> Program? {
        let active = Program.Status.active.rawValue
        var descriptor = FetchDescriptor<Program>(
            predicate: #Predicate { $0.statusRaw == active }, sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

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

    /// One slot as the review reads it; nil for a lift outside the catalog.
    private func reviewSlot(_ slot: Prescription, day: ProgramDay, chain: [Program], history: [Exposure])
        -> ReviewSlot?
    {
        guard let exercise = Catalog.exercise(slot.exerciseID) else { return nil }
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
    private func histories(of ids: Set<String>, before date: Date) -> [String: [Exposure]] {
        let since = date.addingTimeInterval(-Double(Self.historyDays) * 86_400)
        let window = DateInterval(start: since, end: max(since, date))
        var descriptor = WorkoutQuery.completed(in: window)
        descriptor.relationshipKeyPathsForPrefetching = [\.exercises]
        let workouts = (try? context.fetch(descriptor)) ?? []
        // Every set in the window in one read, grouped by exercise: walking each
        // exercise's `sets` reads the store once per exercise.
        var sets: [PersistentIdentifier: [SetInput]] = [:]
        for set in (try? context.fetch(WorkoutQuery.sets(in: window))) ?? [] where set.isLogged {
            guard let exercise = set.exercise?.persistentModelID else { continue }
            sets[exercise, default: []].append(set.input)
        }
        var histories: [String: [Exposure]] = [:]
        for workout in workouts {
            for exercise in workout.exercises where ids.contains(exercise.exerciseID) {
                guard histories[exercise.exerciseID, default: []].count < Self.reviewSessions else { continue }
                histories[exercise.exerciseID, default: []].append(
                    Exposure(
                        localDate: workout.localDate, sets: sets[exercise.persistentModelID] ?? [],
                        deload: workout.deload))
            }
        }
        return histories
    }

    private func lifter() -> Athlete? {
        var descriptor = FetchDescriptor<Athlete>(sortBy: [SortDescriptor(\.createdAt)])
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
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
            ? plan.deload?.weeks.contains(next.weeks) ?? false : next.weeks >= BlockReviewer.checkInWeeks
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
        let deload = weeks >= BlockReviewer.checkInWeeks ? PlanDeload(weeks: [weeks]) : nil
        return [.setWeeks(weeks), .setDeload(deload)]
    }

    private static func wire(_ bounds: Bounds) -> WireRange {
        WireRange(min: bounds.min, max: bounds.max)
    }
}
