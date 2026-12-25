import Contracts
import Foundation
import Training

/// What bringing up a muscle does to a program: the sets it gains, the muscles
/// that hold on fewer, and the week that comes out of it.
public struct BringUpTrade: Hashable, Sendable {
    /// A muscle coming up, and its sets a week before and after.
    public struct Gain: Hashable, Sendable, Identifiable {
        public let muscle: BlockChoices.Focus
        public let from: Double
        public let to: Double
        public var id: BlockChoices.Focus { muscle }
    }

    /// A muscle that holds on fewer sets.
    public struct Hold: Hashable, Sendable, Identifiable {
        public let group: MuscleGroup
        public let from: Double
        public let to: Double
        public var id: MuscleGroup { group }
    }

    /// The muscles to choose from, top to bottom.
    public static let choices: [BlockChoices.Focus] = [
        .chest, .back, .sideDelts, .biceps, .triceps, .quads, .hamstrings, .glutes, .calves,
    ]

    public let gains: [Gain]
    public let holds: [Hold]
    /// The most minutes any workout gets longer by.
    public let minutes: Int
    /// The program to go back to afterwards.
    public let before: ProgramSpec
    public let after: ProgramSpec

    public var muscles: [BlockChoices.Focus] { gains.map(\.muscle) }

    /// Nil when a muscle picked can't gain sets: it already gets as many as help it, or no lift for it fits.
    /// - Parameters:
    ///   - now: the week the lifter trains today, which the numbers compare with.
    ///   - even: the week to move sets in, and to go back to; the same one unless another muscle was coming up.
    public init?(_ muscles: [BlockChoices.Focus], now: ProgramSpec, even: ProgramSpec, for lifter: ReadyProgram.Input) {
        let raised = Self.raise(muscles, in: even, for: lifter)
        let gains = muscles.map {
            Gain(muscle: $0, from: $0.sets(in: now.days), to: $0.sets(in: raised.days))
        }
        guard !gains.isEmpty, gains.allSatisfy({ $0.to >= $0.from + Self.leastGain }) else { return nil }
        self.gains = gains
        let after = Dictionary(uniqueKeysWithValues: Self.groups(raised.days).map { ($0.group, $0.sets) })
        let coming = Set(muscles.map(\.group))
        holds = Self.groups(now.days).compactMap { row in
            let to = after[row.group] ?? 0
            guard !coming.contains(row.group), row.sets - to >= Self.leastHold else { return nil }
            return Hold(group: row.group, from: row.sets, to: to)
        }
        let time = zip(now.days, raised.days).map { PlanText.seconds($0.1) - PlanText.seconds($0.0) }
        minutes = Int((Double(max(0, time.max() ?? 0)) / 60).rounded())
        before = even
        self.after = raised
    }

    /// The trade worked out off the main actor, so the tap that asks for it never waits.
    @concurrent
    public static func make(
        _ muscles: [BlockChoices.Focus], now: ProgramSpec, even: ProgramSpec, for lifter: ReadyProgram.Input
    ) async -> BringUpTrade? {
        BringUpTrade(muscles, now: now, even: even, for: lifter)
    }

    /// Fewer more sets than this is not worth six weeks.
    private static let leastGain = 1.0
    /// Half a set less from helping on another lift is not worth a row.
    private static let leastHold = 1.0
    private static let smallReps = WireRange(min: 10, max: 15)
    private static let bigReps = WireRange(min: 8, max: 12)

    private static func groups(_ days: [ProgramDay]) -> [PlanVolume.Row] {
        PlanVolume.weekly(days) { Catalog.exercise($0)?.input }
    }

    // MARK: The week

    private static func raise(
        _ muscles: [BlockChoices.Focus], in plan: ProgramSpec, for lifter: ReadyProgram.Input
    ) -> ProgramSpec {
        let days = plan.days.map { day in
            BringUp.Day(
                key: day.dayKey,
                lifts: day.prescriptions.map { .init(slotKey: $0.slotKey, exercise: $0.exerciseID, sets: $0.sets) })
        }
        let rests = Dictionary(
            plan.days.flatMap(\.prescriptions).map { ($0.slotKey, $0.restSeconds) },
            uniquingKeysWith: { first, _ in first })
        let week = BringUp.plan(
            days, muscles: muscles.map(\.muscles),
            for: .init(
                experience: lifter.experience, age: lifter.age, goal: Goal(rawValue: plan.goal) ?? .general,
                exercise: { Catalog.exercise($0)?.input },
                liftsToAdd: { muscle in
                    guard let lead = ReadyPrograms.focusLifts[muscle] else { return [] }
                    return ([lead] + (ReadyProgram.library.lifts[lead]?.swaps ?? [])).filter(lifter.canDo)
                },
                setSeconds: { lift in
                    PlanText.setSeconds(lift.exercise, rest: lift.slotKey.flatMap { rests[$0] ?? nil })
                }))
        var raised = plan
        raised.focus = muscles.compactMap(\.muscles.first?.rawValue)
        raised.days = zip(plan.days, week).map { rebuilt($0, as: $1) }
        raised.days = PlanKeys.assigningKeys(raised.days)
        return raised
    }

    /// The program's day with the new sets, order and lifts. A day with a superset keeps its order, so pairs stay together.
    private static func rebuilt(_ day: ProgramDay, as new: BringUp.Day) -> ProgramDay {
        var slots = new.lifts.map { lift in
            guard var slot = day.prescriptions.first(where: { $0.slotKey == lift.slotKey }) else { return added(lift) }
            slot.sets = lift.sets
            return slot
        }
        if day.prescriptions.contains(where: { $0.superset != nil }) {
            let order = day.prescriptions.map(\.slotKey)
            let place = { (slot: Prescription) in order.firstIndex(of: slot.slotKey) ?? order.count }
            slots.sort { place($0) < place($1) }
        }
        var day = day
        day.prescriptions = slots
        return day
    }

    private static func added(_ lift: BringUp.Lift) -> Prescription {
        let isBig = Catalog.exercise(lift.exercise)?.mechanic == .compound
        return Prescription(
            slotKey: "", exerciseID: lift.exercise, sets: lift.sets, reps: isBig ? bigReps : smallReps, target: .rpe,
            rpe: CoachFixer.effort)
    }
}

extension BlockChoices.Focus {
    /// Hard sets a week. The back counts as one; a part of the arms or shoulders on its own.
    func sets(in days: [ProgramDay]) -> Double {
        let exercise = { (id: String) in Catalog.exercise(id)?.input }
        guard muscles.count == 1, let muscle = muscles.first else {
            return PlanVolume.weekly(days, exercise: exercise).first { $0.group == group }?.sets ?? 0
        }
        let week = days.map { day in
            BringUp.Day(
                key: day.dayKey,
                lifts: day.prescriptions.map { .init(slotKey: $0.slotKey, exercise: $0.exerciseID, sets: $0.sets) })
        }
        return BringUp.sets(of: muscle, in: week, exercise: exercise)
    }

    /// Whether the lift is there for this muscle, not only helped by it.
    func isTrained(by exerciseID: String) -> Bool {
        let own = Set(muscles.map(\.rawValue))
        return !own.isDisjoint(with: Catalog.exercise(exerciseID)?.primaryMuscles ?? [])
    }
}
