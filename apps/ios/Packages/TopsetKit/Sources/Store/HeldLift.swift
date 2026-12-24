import Contracts
import Foundation
import SwiftData
import Training

/// One of the program's big lifts, from before a weight goal to now: while
/// losing, holding it is how a lifter knows the muscle is staying.
public struct HeldLift: Hashable, Sendable, Identifiable {
    public let lift: BringUpResult.Lift
    public var id: String { lift.id }
    public var isHeld: Bool { lift.isHeld }

    /// How many show.
    private static let most = 3

    /// The compound lifts trained both before the goal and since, worked out off the main actor.
    @concurrent
    public static func read(
        _ goal: WeightGoal, in plan: ProgramSpec, container: ModelContainer, at date: Date = .now
    ) async -> [HeldLift] {
        lifts(in: plan, goal: goal, context: ModelContext(container), at: date)
    }

    static func lifts(in plan: ProgramSpec, goal: WeightGoal, context: ModelContext, at date: Date) -> [HeldLift] {
        let before = BringUpResult.bests(plan, in: context, before: goal.startedAt)
        let now = BringUpResult.bests(plan, in: context, before: date, since: goal.startedAt)
        var seen: Set<String> = []
        let big = plan.days.flatMap(\.prescriptions).map(\.exerciseID).filter {
            Catalog.exercise($0)?.mechanic == .compound && seen.insert($0).inserted
        }
        return big.lazy.compactMap { id in
            guard let start = before[id], let now = now[id] else { return nil }
            return HeldLift(lift: .init(exerciseID: id, start: start, now: now))
        }
        .prefix(most).map(\.self)
    }

    /// "195 × 6, same as before", "200 × 6, up from 195 × 6".
    public var detail: String {
        let (now, start) = (CoachText.set(lift.now), CoachText.set(lift.start))
        if lift.now == lift.start { return String(localized: "\(now), same as when you started") }
        return isHeld
            ? String(localized: "\(now), started at \(start)") : String(localized: "\(now), down from \(start)")
    }
}
