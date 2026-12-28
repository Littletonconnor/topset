import Contracts
import Foundation
import SwiftData
import Training

/// Lifting around the week's runs: the leg day a long or hard run is too close
/// to, and what the lifter picks to do about it.
extension ProgramBook {
    /// The leg day today or tomorrow that a run asks to change. Nothing in a
    /// lighter week, after time off, or once that day was changed. Only
    /// the reads run on the main actor.
    public func legsAfterRun(at now: Date = .now) async -> LegsAfterRun? {
        guard let program = activeProgram(), let calendar = program.calendar else { return nil }
        let ran = recentRuns(at: now)
        // Most lifters don't run: nothing else to read.
        guard !ran.isEmpty, let running = running(program, now: now), layoff(of: program, at: now) == nil,
            timeOff(of: program, at: now) == nil
        else { return nil }
        let week = calendar.week(of: now)
        let deload = program.current?.plan.deload?.weeks ?? []
        let lighter = [week, week + 1].filter { deload.contains($0) || calendar.isEasy(week: $0) }
        let legs = await LegsAfterRun.find(in: running, ran: ran, lighterWeeks: Set(lighter), now: now)
        guard let legs, fewerSets(legs.day, week: legs.week, in: program).isEmpty else { return legs }
        // That week already runs two sets of each: nothing to take off.
        return legs.without(.fewerSets)
    }

    /// The runs that keep hard leg work off some days; nil for a lifter who hasn't run lately.
    func tiringRuns(at now: Date) -> TiringRuns? {
        let ran = recentRuns(at: now)
        return ran.isEmpty ? nil : TiringRuns(ran.compactMap(\.tiring), today: LocalDate.string(for: now))
    }

    private func recentRuns(at now: Date) -> [RunSummary] {
        RunQuery.runs(in: context, since: now.addingTimeInterval(-Double(TiringRuns.days) * 86_400))
    }

    /// Does one of them and gives back the change-log lines it wrote, for Undo.
    /// A workout that goes first writes nothing: it only has to be started.
    public func fix(
        _ legs: LegsAfterRun, _ fix: LegsAfterRun.Fix, in program: Program, at now: Date = .now
    ) -> [ChangeEntry] {
        let entries: [ChangeEntry?]
        switch fix {
        case .move(let date, let other):
            var moves = [(legs.day, date)]
            if let other { moves.append((other, legs.date)) }
            entries = moves.map { day, date in
                change([.moveDay(to: LocalDate.string(for: date))], on: (day, legs.week), in: program, at: now).flatMap(
                    entry(adding:))
            }
        case .everyWeek(let date, let other):
            entries = [trade(legs, for: (date, other), in: program, at: now)]
        case .fewerSets:
            let changes = fewerSets(legs.day, week: legs.week, in: program)
            entries = [
                change(changes, on: (legs.day, legs.week), in: program, at: now).flatMap(entry(adding:))
            ]
        case .first: entries = []
        }
        Diagnostics.note("leg day changed after a run", area: "programs", ["kind": .name(fix.id)])
        return entries.compactMap(\.self)
    }

    /// The two weekdays trade places in the program, from leg day's week on.
    private func trade(
        _ legs: LegsAfterRun, for place: (date: Date, day: ProgramDay?), in program: Program, at now: Date
    ) -> ChangeEntry? {
        guard var plan = program.current?.plan, let calendar = program.calendar else { return nil }
        plan.days = calendar.inWeekOrder(
            LegsAfterRun.trading(legs.day, to: calendar.weekday(of: place.date), with: place.day, in: plan.days))
        return save(plan, to: program, fromWeek: legs.week, at: now).flatMap { entry(creating: $0, of: program) }
    }

    /// Down to two sets for each leg lift, from what that week runs. A change takes off three at most.
    private func fewerSets(_ day: ProgramDay, week: Int, in program: Program) -> [AdjustOp] {
        sessionPlan(day, in: program, week: week).slots.map(\.prescription)
            .filter(WeekMoves.isLegLift)
            .flatMap { lift in
                stride(from: lift.sets - LegsAfterRun.sets, to: 0, by: -3).map {
                    AdjustOp.changeSets(slotKey: lift.slotKey, delta: -min($0, 3))
                }
            }
    }

    /// The same for every leg day left in the week after the newest finished one: the change-log lines it wrote.
    func fewerLegSets(in program: Program, at now: Date) -> [ChangeEntry] {
        let builder = CheckInBuilder(context: context)
        let week = builder.newestDone(of: program, at: now) + 1
        return builder.legDays(of: program, week: week).compactMap { day in
            change(fewerSets(day, week: week, in: program), on: (day, week), in: program, at: now)
                .flatMap(entry(adding:))
        }
    }
}

extension LegsAfterRun {
    /// Worked out off the main actor from what `ProgramBook` read.
    @concurrent
    static func find(
        in running: WorkoutReminderPlan.Running, ran: [RunSummary], lighterWeeks: Set<Int>, now: Date
    ) async -> LegsAfterRun? {
        let runs = TiringRuns(ran.compactMap(\.tiring), today: LocalDate.string(for: now))
        return LegDayPlanner(running, runs: runs, ran: ran, lighterWeeks: lighterWeeks, now: now).offer()
    }
}
