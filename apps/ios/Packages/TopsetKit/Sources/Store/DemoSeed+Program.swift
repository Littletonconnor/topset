import Contracts
import Foundation
import SwiftData

/// The program in the demo, as Claude actually sent one through the MCP
/// server: four days, four or five exercises each, loads only on the main
/// lifts, RPE targets on the rest, a timed plank, deloads in weeks 4 and 8.
extension DemoSeed {
    /// Claude's 8-week program, started on `startOn`, with its draft of the
    /// next program waiting for review.
    static func runClaudeProgram(startOn: Date, in context: ModelContext, at now: Date) {
        ProgramBook(context: context).start(
            claudeProgram, startOn: startOn, by: Authorship(name: "Claude", reason: claudeReason, accepted: true),
            at: now)
        context.insert(Proposal(nextBlock(at: now)))
    }

    /// The goals Topset sets for the running program.
    static func setGoals(in context: ModelContext, at now: Date) {
        let book = ProgramBook(context: context)
        guard let program = book.activeProgram(), let plan = program.current?.plan, let schedule = program.calendar
        else { return }
        // Set while there was still time to hit them, as a lifter in a lighter last week would have them.
        let day = min(now, schedule.lastDate(week: plan.lastFullWeek))
        guard let goals = CheckInBuilder(context: context).programGoals(program, at: day) else { return }
        book.setMissing(goals, for: program, at: day)
    }

    static let claudeReason =
        "Four days, one main lift each, so every lift gets a heavy day and a full week to recover."

    static var claudeProgram: ProgramSpec {
        ProgramSpec(
            name: "8-week strength starter", goal: "strength", weeks: 8, deload: PlanDeload(weeks: [4, 8]),
            days: [
                ProgramDay(
                    dayKey: "squat", name: "Squat", weekday: .mon,
                    prescriptions: [
                        main("back-squat", 235), rpe("romanian-deadlift", 3, 8...10, rest: 150),
                        free("seated-leg-press", 3, 10...12, rest: 150),
                        free("seated-leg-curl", 3, 12...12, rest: 90),
                        Prescription(
                            slotKey: "", exerciseID: "plank", sets: 3, reps: WireRange(min: 1, max: 1),
                            target: .time(seconds: 45), restSeconds: 60),
                    ]),
                ProgramDay(
                    dayKey: "bench", name: "Bench", weekday: .tue,
                    prescriptions: [
                        main("barbell-bench-press", 190), rpe("barbell-row", 4, 8...10, rest: 150),
                        rpe("dumbbell-bench-press", 3, 8...10, rest: 150),
                        free("single-arm-cable-rear-delt-fly", 3, 12...15, rest: 90),
                        free("triceps-bar-pushdown", 3, 10...12, rest: 90),
                    ]),
                ProgramDay(
                    dayKey: "deadlift", name: "Deadlift", weekday: .wed,
                    prescriptions: [
                        main("deadlift", 235), rpe("front-squat", 3, 4...6, rest: 150),
                        free("pull-up", 3, 6...8, rest: 150),
                        free("hanging-knee-raise", 3, 10...12, rest: 90),
                    ]),
                ProgramDay(
                    dayKey: "upper", name: "Upper", weekday: .fri,
                    prescriptions: [
                        rpe("overhead-press", 4, 5...7, rest: 150),
                        free("single-arm-dumbbell-row", 3, 10...12, rest: 150),
                        free("dumbbell-lateral-raise", 3, 12...15, rest: 90),
                        free("close-grip-bench-press", 3, 6...8, rest: 150),
                        free("dumbbell-curl", 3, 10...12, rest: 90),
                    ]),
            ])
    }

    /// Claude's draft of the block after this one, waiting for review.
    static func nextBlock(at now: Date) -> ProposalRecord {
        var spec = claudeProgram
        spec.name = "Strength 2"
        spec.weeks = 6
        spec.deload = PlanDeload(weeks: [6])
        return ProposalRecord(
            id: ProposalID(), createdAt: now.addingTimeInterval(-3 * 3600),
            author: Actor(kind: .ai, connectionId: "con_demo", name: "Claude"), programID: nil,
            title: "Strength 2",
            reason:
                "Squat and bench moved up every week on 4–6 reps. Six weeks of 3–5 reps pushes the main lifts while accessories stay the same.",
            diff: ProposalDiff(fromVersion: nil, toVersion: nil, effectiveFromWeek: nil, items: [], unchanged: nil),
            status: .pending, expiresAt: now.addingTimeInterval(7 * 86_400), payload: .newProgram(spec))
    }

    /// The day's main lift: 4 × 4–6 @ 7–8 from a load, 3 minutes' rest.
    private static func main(_ exercise: String, _ load: Double) -> Prescription {
        Prescription(
            slotKey: "", exerciseID: exercise, sets: 4, reps: WireRange(min: 4, max: 6), target: .load(lb: load),
            rpe: WireRange(min: 7, max: 8), restSeconds: 180, stepLb: 5)
    }

    /// An exercise without a starting load: pick one that lands the RPE.
    private static func rpe(_ exercise: String, _ sets: Int, _ reps: ClosedRange<Double>, rest: Int) -> Prescription {
        var slot = free(exercise, sets, reps, rest: rest)
        slot.rpe = WireRange(min: 7, max: 8)
        return slot
    }

    /// An accessory with no RPE asked: a weight for the top of the range.
    private static func free(_ exercise: String, _ sets: Int, _ reps: ClosedRange<Double>, rest: Int) -> Prescription {
        Prescription(
            slotKey: "", exerciseID: exercise, sets: sets, reps: WireRange(min: reps.lowerBound, max: reps.upperBound),
            target: .rpe, restSeconds: rest)
    }
}
