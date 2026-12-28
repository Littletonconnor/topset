import Contracts
import Foundation
import SwiftData
import Training

extension ProgramFit {
    /// One tap's worth of fixing: the plan with the change made, or the lift to swap in.
    public enum Repair: Hashable, Sendable {
        case plan(ProgramSpec)
        case swap(slotKey: String, exerciseID: String)
    }

    /// A row of the check, with the repair its button makes; nil when only the lifter can choose.
    public struct Finding: Hashable, Sendable {
        public let row: Row
        public let repair: Repair?
    }

    /// The fit check for `plan` with each row's repair. Call it when the plan
    /// changes and keep the result; it reads the store.
    @MainActor
    public static func findings(_ plan: ProgramSpec, in modelContext: ModelContext) -> [Finding] {
        let athlete = Profile(context: modelContext).current()
        return findings(plan, context: context(for: plan, athlete: athlete, in: modelContext))
    }

    static func findings(_ plan: ProgramSpec, context: Context) -> [Finding] {
        let input = input(for: plan, context: context)
        return ProgramFit(input).rows.map { row in
            let change = change(for: row, in: input)
            return Finding(row: row, repair: change.flatMap { repair($0, plan: plan, context: context) })
        }
    }

    private static func repair(_ change: Change, plan: ProgramSpec, context: Context) -> Repair? {
        switch change {
        case .sets(let group, let sets):
            return edited(plan, CheckInSignals.edits(slots(of: plan) { $0.group }, group: group, change: sets))
        case .bringUp(let muscle, let sets):
            guard let group = muscle.group else { return nil }
            let own = slots(of: plan) { $0 == muscle ? group : nil }
            return edited(plan, CheckInSignals.edits(own, group: group, change: sets))
        case .trim(let day, let sets):
            guard plan.days.indices.contains(day) else { return nil }
            return .plan(trimmed(plan, day: day, by: sets))
        case .move(let day, let weekday):
            guard plan.days.indices.contains(day), let weekday = Weekday(rawValue: weekday) else { return nil }
            var plan = plan
            plan.days[day].weekday = weekday
            return .plan(plan)
        case .swap(let day, let exercise):
            return swap(day: day, exercise: exercise, plan: plan, context: context)
        case .first(let muscle, let day):
            guard plan.days.indices.contains(day),
                let at = plan.days[day].prescriptions.firstIndex(where: { trains($0, muscle) })
            else { return nil }
            var plan = plan
            plan.days[day].prescriptions.insert(plan.days[day].prescriptions.remove(at: at), at: 0)
            return .plan(plan)
        }
    }

    private static func trains(_ item: Prescription, _ muscle: Muscle) -> Bool {
        Catalog.exercise(item.exerciseID)?.primaryMuscles.contains(muscle.rawValue) ?? false
    }

    /// The plan's lifts as the weekly check-in moves sets between them.
    private static func slots(of plan: ProgramSpec, group: (Muscle) -> MuscleGroup?) -> [ReviewSlot] {
        plan.days.flatMap { day in
            day.prescriptions.compactMap { item in
                Catalog.exercise(item.exerciseID).map { exercise in
                    ReviewSlot(
                        dayKey: day.dayKey, slotKey: item.slotKey, exerciseId: item.exerciseID, sets: item.sets,
                        reps: nil, rpe: nil,
                        group: exercise.primaryMuscles.compactMap { Muscle(rawValue: $0).flatMap(group) }.first,
                        mechanic: exercise.mechanic,
                        exercise: .init(loadingType: exercise.loadingType, tracking: exercise.tracking), history: [],
                        blocksAtRange: 1)
                }
            }
        }
    }

    private static func edited(_ plan: ProgramSpec, _ edits: [NextBlock.Edit]) -> Repair? {
        guard !edits.isEmpty else { return nil }
        return Diagnostics.attempt { try plan.applying(edits.map(BlockCheckIn.op)) }.map(Repair.plan)
    }

    /// One set at a time off the day's lift with the most, the later one of a tie, never its last.
    private static func trimmed(_ plan: ProgramSpec, day: Int, by sets: Int) -> ProgramSpec {
        var plan = plan
        for _ in 0..<sets {
            let items = plan.days[day].prescriptions
            guard let most = items.map(\.sets).max(), most > 1,
                let at = items.lastIndex(where: { $0.sets == most })
            else { break }
            plan.days[day].prescriptions[at].sets -= 1
        }
        return plan
    }

    /// The best lift in its place that the gym has and the lifter's limits allow, one the day doesn't have yet.
    private static func swap(day: Int, exercise: Int, plan: ProgramSpec, context: Context) -> Repair? {
        guard plan.days.indices.contains(day) else { return nil }
        let items = plan.days[day].prescriptions.filter { Catalog.exercise($0.exerciseID) != nil }
        guard items.indices.contains(exercise) else { return nil }
        let fit = SwapFit(
            equipment: context.gymName == nil ? nil : Array(context.kit), removed: context.removed,
            avoidPatterns: Swaps.avoidedPatterns(context.lifter.constraints.map { ($0.area, $0.note) }),
            logged: context.logged)
        let taken = Set(items.map(\.exerciseID))
        return Catalog.alternatives(to: items[exercise].exerciseID, fit: fit)
            .first { !taken.contains($0.id) }
            .map { .swap(slotKey: items[exercise].slotKey, exerciseID: $0.id) }
    }
}
