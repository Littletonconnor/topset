import Contracts
import Foundation
import SwiftData

/// A program of three phases as Claude sends one: the same four days
/// throughout, with the main lifts on fewer, heavier reps in each phase.
extension DemoSeed {
    /// The program running since `startOn`, and Claude's draft of another waiting for review.
    static func runPhases(startOn: Date, in context: ModelContext, at now: Date) {
        importHistory(csv(now: now, weeks: 2), into: context, at: now)
        ProgramBook(context: context).start(
            phasedProgram("Winter Strength"), startOn: startOn, by: Authorship(name: "Claude", reason: phasesReason),
            at: startOn)
        var draft = nextBlock(at: now)
        draft.title = "Spring Strength"
        draft.reason = phasesReason
        draft.payload = .newProgram(phasedProgram("Spring Strength"))
        context.insert(Proposal(draft))
    }

    static let phasesReason = "Build the lifts with more reps, load them heavier, then peak."

    static func phasedProgram(_ name: String) -> ProgramSpec {
        let base = claudeProgram
        return ProgramSpec(
            name: name, goal: "strength", weeks: 4, days: main(base.days, sets: 4, reps: 6...8, share: 0.95),
            phaseName: "More Reps",
            laterPhases: [
                PlanPhase(name: "Heavier", weeks: 4, days: main(base.days, sets: 5, reps: 3...5, share: 1.05)),
                PlanPhase(name: "Peak", weeks: 3, days: main(base.days, sets: 4, reps: 1...3, share: 1.15)),
            ])
    }

    /// The days with each one's first lift on a phase's own sets and reps, and its load to match.
    private static func main(
        _ days: [ProgramDay], sets: Int, reps: ClosedRange<Double>, share: Double
    ) -> [ProgramDay] {
        days.map { day in
            var day = day
            guard var lift = day.prescriptions.first else { return day }
            lift.sets = sets
            lift.reps = WireRange(min: reps.lowerBound, max: reps.upperBound)
            if let load = lift.target.loadLb { lift.target = .load(lb: (load * share / 5).rounded() * 5) }
            day.prescriptions[0] = lift
            return day
        }
    }
}
