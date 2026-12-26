import Contracts
import Foundation
import SwiftData
import Training

/// Building the running program up to a max day, and picking it up again after.
extension ProgramBook {
    /// Starts the build-up. A program that would end first runs on for as long
    /// as it needs; a lifter with none gets the tested lifts two days a week.
    @discardableResult
    public func startMaxDay(
        on day: Date, lifts: [MaxDayRun.Lift], at now: Date = .now, calendar: Calendar = .current
    ) -> MaxDayRun {
        if let old = MaxDayRun.read(defaults) {
            takeOut(old, at: now)
            MaxDayRun.forget(defaults)
        }
        let first = calendar.date(byAdding: .day, value: 1 - MaxDay.weeks * 7, to: calendar.startOfDay(for: day)) ?? now
        var run = MaxDayRun(day: day, startedOn: max(first, calendar.startOfDay(for: now)), lifts: lifts)
        if runningProgram(at: now) == nil {
            let plan = Self.twoDays(lifts, before: day, from: run.firstDate, calendar: calendar)
            run.ownProgramID = start(plan, startOn: run.firstDate, at: now).id
        }
        fit(&run, at: now)
        run.save(defaults)
        Diagnostics.note(
            "max day build-up started", area: "programs",
            ["lifts": .int(lifts.count), "days": .int(run.daysOut(on: now)), "own": .bool(run.ownProgramID != nil)])
        return run
    }

    /// The same build-up a week later: this week's weights again.
    public func moveMaxDay(_ run: MaxDayRun, at now: Date = .now, calendar: Calendar = .current) {
        guard let later = calendar.date(byAdding: .day, value: 7, to: run.date) else { return }
        var moved = run
        takeOutRests(run, at: now)
        moved.day = LocalDate.string(for: later)
        moved.keptOn = LocalDate.string(for: now)
        // What week 5 showed is lifted again.
        for index in moved.lifts.indices { moved.lifts[index].shownLb = nil }
        fit(&moved, at: now)
        moved.save(defaults)
        Diagnostics.note("max day moved", area: "programs", ["days": .int(moved.daysOut(on: now))])
    }

    /// Leaves the date as it is, and asks no more about this week.
    public func keepMaxDay(_ run: MaxDayRun, at now: Date = .now) {
        var kept = run
        kept.keptOn = LocalDate.string(for: now)
        kept.save(defaults)
        Diagnostics.note("max day kept", area: "programs")
    }

    /// Ends the build-up: the program goes on as it was.
    public func stopMaxDay(_ run: MaxDayRun, at now: Date = .now) {
        takeOut(run, at: now)
        MaxDayRun.forget(defaults)
        Diagnostics.note("max day build-up stopped", area: "programs")
    }

    // MARK: What it changes in the program

    /// The program running now or about to; nil once its last week has passed.
    func runningProgram(at now: Date) -> Program? {
        activeProgram().flatMap { program in
            program.calendar.map { $0.week(of: now) <= $0.weeks } == true ? program : nil
        }
    }

    /// Makes room for the day: weeks enough, and rest around it on set days.
    private func fit(_ run: inout MaxDayRun, at now: Date) {
        guard let program = runningProgram(at: now), var plan = program.current?.plan, let calendar = program.calendar
        else { return }
        // The week after is an easy one, in the program too.
        let last = min(Self.mostWeeks, calendar.week(of: run.date.addingTimeInterval(7 * 86_400)))
        if last > plan.weeks {
            let from = run.added?.programID == program.id ? run.added?.from : nil
            run.added = .init(programID: program.id, from: from ?? plan.weeks, to: last)
            plan.weeks = last
            save(plan, to: program, at: now)
        }
        guard !ProgramCalendar.runsOnAnyDays(plan.days) else { return }
        let weeks = MaxDayWeeks(run: run, days: plan.days, calendar: program.calendar ?? calendar)
        let week = calendar.week(of: run.date)
        run.restIDs = (max(1, week - 1)...max(1, week)).flatMap { week in
            plan.days.compactMap { day -> String? in
                let date = weeks.date(of: day, week: week)
                guard date >= Calendar.current.startOfDay(for: now), Self.isOff(day, on: date, week: week, in: weeks)
                else { return nil }
                return change([.skipDay], on: (day, week), in: program, at: now)?.id
            }
        }
    }

    /// The two days before and the day itself, and a workout of the last week with none of the lifts tested.
    private static func isOff(_ day: ProgramDay, on date: Date, week: Int, in weeks: MaxDayWeeks) -> Bool {
        let out = weeks.run.daysOut(on: date)
        if MaxDay.isRest(daysOut: out) { return true }
        guard weeks.run.week(on: date) == MaxDay.weeks else { return false }
        return !weeks.run.lifts.contains { weeks.dose($0, on: day, week: week) != nil }
    }

    static let mostWeeks = 26

    /// After the program's weeks move, or another one takes over: the rest days fall around the day again.
    func refitMaxDay(at now: Date) {
        guard var run = MaxDayRun.current(defaults, at: now) else { return }
        takeOutRests(run, at: now)
        fit(&run, at: now)
        run.save(defaults)
    }

    private func takeOutRests(_ run: MaxDayRun, at now: Date) {
        for id in run.restIDs {
            guard let override = findOverride(id), let entry = entry(adding: override) else { continue }
            undo(entry, at: now)
        }
    }

    private func takeOut(_ run: MaxDayRun, at now: Date) {
        takeOutRests(run, at: now)
        if let id = run.ownProgramID, let own = findProgram(id) { stop(own, at: now) }
        if let added = run.added, let program = findProgram(added.programID), var plan = program.current?.plan,
            plan.weeks == added.to
        {
            // Never shorter than the week it is in.
            plan.weeks = max(added.from, min(added.to, program.calendar?.week(of: now) ?? added.from))
            save(plan, to: program, at: now)
        }
    }

    /// The tested lifts on two days: the weekday of the day itself, so the
    /// last heavy one is a week before, and three days earlier.
    static func twoDays(
        _ lifts: [MaxDayRun.Lift], before day: Date, from start: Date, calendar: Calendar = .current
    ) -> ProgramSpec {
        let weekday = { (back: Int) -> Weekday in
            let date = calendar.date(byAdding: .day, value: -back, to: day) ?? day
            return Weekday.allCases[(calendar.component(.weekday, from: date) + 5) % 7]
        }
        // With another lift to train, one deadlift day a week is plenty.
        let second = lifts.count > 1 ? lifts.filter { $0.kind != .deadlift } : lifts
        let days = [
            ("a", String(localized: "Day 1"), MaxDay.lastLight, lifts), ("b", String(localized: "Day 2"), 0, second),
        ]
        .map { key, name, back, lifts in
            ProgramDay(
                dayKey: "max-day-\(key)", name: name, weekday: weekday(back),
                prescriptions: lifts.enumerated().map { index, lift in
                    Prescription(
                        slotKey: "max-day-\(key).\(index + 1)", exerciseID: lift.exerciseID, sets: 3,
                        reps: WireRange(min: 5, max: 5), target: .percentOfE1RM(75, maxLb: lift.maxLb),
                        rpe: WireRange(min: 7, max: 8), restSeconds: 180)
                })
        }
        let span = calendar.dateComponents([.day], from: start, to: day).day ?? 0
        return ProgramSpec(
            name: String(localized: "Max day build-up"), goal: Goal.strength.rawValue, weeks: max(1, span / 7 + 2),
            startOn: LocalDate.string(for: start), days: days)
    }
}

extension ProgramBook {
    /// Whether a build-up puts a lift the program doesn't have on one of its days.
    func maxDayAdds(_ exerciseID: String, to day: ProgramDay, in program: Program, at now: Date) -> Bool {
        guard let run = MaxDayRun.current(defaults, at: now), let days = program.current?.plan.days,
            let calendar = program.calendar, run.testing(defaults).contains(where: { $0.exerciseID == exerciseID })
        else { return false }
        return MaxDayWeeks(run: run, days: days, calendar: calendar).hosts(exerciseID)
            .contains { $0.dayKey == day.dayKey }
    }
}
