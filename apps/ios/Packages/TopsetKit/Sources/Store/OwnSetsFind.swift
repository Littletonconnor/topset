import Contracts
import Foundation
import Training

/// The number of weekly sets one muscle did best on, found in the lifter's
/// own log: the number to go back to, what each number gained, and how the
/// running program gets there.
public struct OwnSetsFind: Hashable, Sendable {
    public let programID: String
    public let own: OwnSets
    /// The stretch of weeks to go back to.
    public let best: OwnSets.Stretch
    public let verdict: OwnSets.Verdict
    /// The muscle's sets a week in the program now.
    public let planned: Double
    /// Minutes of training a week the change saves; below zero, minutes it adds.
    public let minutes: Int

    public var group: MuscleGroup { own.group }
    /// How many sets a week the change adds; below zero, how many it takes off.
    var change: Int { best.sets - Int(planned.rounded()) }

    /// Nil when the log can't tell, or the program can't get to the number.
    /// - Parameter changed: the plan with the muscle's sets moved by this many.
    init?(_ own: OwnSets, program: Program, plan: ProgramSpec, changed: (Int) -> ProgramSpec?) {
        guard let planned = Self.sets(own.group, in: plan), let band = PeriodVolume.groupTargets[own.group],
            let answer = own.answer(planned: planned, band: band),
            let after = changed(answer.stretch.sets - Int(planned.rounded())),
            let reached = Self.sets(own.group, in: after), abs(reached - Double(answer.stretch.sets)) < 1
        else { return nil }
        programID = program.id
        self.own = own
        best = answer.stretch
        verdict = answer.verdict
        self.planned = planned
        minutes = Self.minutes(plan) - Self.minutes(after)
    }

    /// The stretches the picture shows, oldest first: the best, the one the program is on, and the newest others.
    public var shown: [OwnSets.Stretch] {
        let now = own.stretch(near: planned)
        let must = own.stretches.filter { $0 == best || $0 == now }
        let rest = own.stretches.filter { !must.contains($0) }.suffix(Self.columns - must.count)
        return own.stretches.filter { must.contains($0) || rest.contains($0) }
    }

    /// Stacks that fit side by side.
    private static let columns = 4

    /// How sure and how big: a better number before a smaller one, then by what it gains or saves.
    var weight: Double {
        guard verdict == .best else { return planned - Double(best.sets) }
        return 1_000 + best.lbMonth - (own.stretch(near: planned)?.lbMonth ?? 0)
    }

    static func sets(_ group: MuscleGroup, in plan: ProgramSpec) -> Double? {
        PlanVolume.weekly(plan.days) { Catalog.exercise($0)?.input }.first { $0.group == group }?.sets
    }

    /// A week's working sets with their rest.
    private static func minutes(_ plan: ProgramSpec) -> Int {
        let seconds = plan.days.flatMap(\.prescriptions).reduce(0) { total, slot in
            total + slot.sets * (45 + (slot.restSeconds ?? Catalog.defaultRest(slot.exerciseID)))
        }
        return seconds / 60
    }
}
