import Contracts
import Foundation
import SwiftData
import Training

/// What the extra sets did: the muscle's own lift from its best set at the
/// start to its best now, and whether the other lifts held on fewer sets.
public struct BringUpResult: Hashable, Sendable {
    /// A lift's best set at the start and now.
    public struct Lift: Hashable, Sendable, Identifiable {
        public let exerciseID: String
        public let start: GoalSet
        public let now: GoalSet
        public var id: String { exerciseID }
        /// At or above where it started, within a day's swing.
        public var isHeld: Bool { BringUpResult.isHeld(now, from: start) }
    }

    /// One lift for each muscle that came up; none before it has sets on both ends.
    public let lifts: [Lift]
    /// Other lifts that held or went up.
    public let held: Int
    /// Other lifts below where they started.
    public let slipped: [String]

    /// Sessions a best set is taken from: one bad day never decides it.
    static let sessions = 4
    /// Within this share of its start, a lift held.
    private static let steady = 0.975

    init(_ run: BringUpRun, now: [String: GoalSet]) {
        var lifts: [Lift] = []
        for muscle in run.muscles {
            let own = run.after.days.flatMap(\.prescriptions).map(\.exerciseID).filter(muscle.isTrained)
            let read = own.lazy.compactMap { id -> Lift? in
                guard let start = run.starts[id], let now = now[id] else { return nil }
                return Lift(exerciseID: id, start: start, now: now)
            }
            if let lift = read.first, !lifts.contains(lift) { lifts.append(lift) }
        }
        self.lifts = lifts
        let others = run.starts.filter { id, _ in !run.muscles.contains { $0.isTrained(by: id) } }
        let read = others.compactMap { id, start in
            now[id].map { (id: id, held: Self.isHeld($0, from: start)) }
        }
        held = read.count(where: \.held)
        slipped = read.filter { !$0.held }.map(\.id).sorted()
    }

    private static func isHeld(_ now: GoalSet, from start: GoalSet) -> Bool { size(now) >= size(start) * steady }

    /// A set's worth: its estimated max, or its reps with no weight added.
    private static func size(_ set: GoalSet) -> Double { set.loadLb > 0 ? set.e1rm : Double(set.reps) }

    /// How a run is going, worked out off the main actor.
    @concurrent
    public static func read(_ run: BringUpRun, in container: ModelContainer, at date: Date = .now) async
        -> BringUpResult
    {
        BringUpResult(run, now: bests(run.after, in: ModelContext(container), before: date, since: run.startedAt))
    }

    /// Each of the program's lifts' best recent set, worked out off the main actor.
    @concurrent
    public static func starts(_ plan: ProgramSpec, in container: ModelContainer, at date: Date = .now) async
        -> [String: GoalSet]
    {
        bests(plan, in: ModelContext(container), before: date)
    }

    static func bests(
        _ plan: ProgramSpec, in context: ModelContext, before date: Date, since start: Date = .distantPast
    ) -> [String: GoalSet] {
        let ids = Set(plan.days.flatMap(\.prescriptions).map(\.exerciseID))
        let first = LocalDate.string(for: start)
        return BlockReviewer(context: context).histories(of: ids, before: date).reduce(into: [:]) { bests, history in
            guard let exercise = Catalog.exercise(history.key) else { return }
            let sessions = history.value.filter { !$0.deload && $0.localDate >= first }.prefix(sessions)
            let sets = sessions.flatMap(\.sets).filter(\.type.isWork)
            guard let best = E1RM.best(sets, tracking: exercise.tracking, loadingType: exercise.loadingType),
                let reps = sets[best.setIndex].reps
            else { return }
            bests[history.key] = GoalSet(loadLb: sets[best.setIndex].loadLb ?? 0, reps: reps)
        }
    }
}
