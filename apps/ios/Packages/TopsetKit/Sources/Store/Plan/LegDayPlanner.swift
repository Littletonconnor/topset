import Contracts
import Foundation
import Training

/// Finds a leg day that falls on a run's tired days and where it could go
/// instead. Moving comes first, because over months the work is worth keeping;
/// fewer sets only when no day is free of legs, runs and the same muscles.
struct LegDayPlanner {
    /// The farthest leg day moves: past this it runs into the next one.
    static let reach = 3

    /// A workout on its date, done or to do.
    private struct Placed {
        let day: ProgramDay
        let week: Int
        let isDone: Bool
        /// Moved, lighter or changed another way already: this week has its answer.
        let isChanged: Bool

        var key: String { "\(week)/\(day.dayKey)" }
    }

    private let running: WorkoutReminderPlan.Running
    private let runs: TiringRuns
    private let ran: [RunSummary]
    private let today: Date
    private let lighterWeeks: Set<Int>
    private let placed: [Date: Placed]
    private let muscles: [String: Set<MuscleGroup>]

    /// - Parameters:
    ///   - ran: the runs `runs` was made from.
    ///   - lighterWeeks: weeks whose leg days are already easy.
    init(
        _ running: WorkoutReminderPlan.Running, runs: TiringRuns, ran: [RunSummary], lighterWeeks: Set<Int>, now: Date
    ) {
        self.running = running
        self.runs = runs
        self.ran = ran
        self.lighterWeeks = lighterWeeks
        let calendar = running.calendar
        today = calendar.startOfDay(now)
        muscles = Dictionary(running.days.map { ($0.dayKey, WeekMoves.hardMuscles($0)) }) { first, _ in first }
        var placed: [Date: Placed] = [:]
        let week = calendar.week(of: now)
        for week in (week - 1)...(week + 1) where (1...max(calendar.weeks, 1)).contains(week) {
            guard let moves = WeekMoves(running, now: now, limit: nil, week: week) else { continue }
            for day in running.days {
                let isDone = moves.done[day.dayKey] != nil
                guard let date = moves.runsOn[day.dayKey], isDone || date >= today else { continue }
                let isChanged = running.changes.contains { $0.week == week && $0.dayKey == day.dayKey }
                placed[date] = Placed(day: day, week: week, isDone: isDone, isChanged: isChanged)
            }
        }
        self.placed = placed
    }

    /// Today's leg day if a run asks for a change, else tomorrow's.
    func offer() -> LegsAfterRun? {
        guard !ProgramCalendar.runsOnAnyDays(running.days) else { return offerOnAnyDays() }
        return [today, adding(1, to: today)].lazy.compactMap(offer).first
    }

    private func offer(on date: Date) -> LegsAfterRun? {
        guard let legs = placed[date], hasLegs(legs.day), !legs.isDone, !legs.isChanged,
            !lighterWeeks.contains(legs.week), let cause = cause(for: date)
        else { return nil }
        var fixes: [LegsAfterRun.Fix] = []
        let longRuns = longRuns(cause)
        if let to = landing(for: legs, on: date) {
            let other = placed[to]?.day
            fixes.append(.move(to: to, with: other))
            if longRuns >= TiringRuns.habitRuns, worksEveryWeek(legs.day, on: date, to: to, with: other) {
                fixes.append(.everyWeek(to: to, with: other))
            }
        }
        // Before a run that may not happen the work is worth more than fresh legs.
        if canCut(legs.day), !fixes.isEmpty || cause.isRun { fixes.append(.fewerSets) }
        guard !fixes.isEmpty else { return nil }
        return LegsAfterRun(
            day: legs.day, date: date, week: legs.week, today: today, cause: cause, longRuns: longRuns, fixes: fixes,
            pegs: pegs(from: min(cause.date, today), run: cause.date))
    }

    // MARK: Runs

    /// The run that day or the day before, else the usual long one the day after.
    private func cause(for date: Date) -> LegsAfterRun.Cause? {
        if let run = tiringRun(on: date) ?? tiringRun(on: adding(-1, to: date)) { return run }
        let next = adding(1, to: date)
        return runs.isUsualLongDay(LocalDate.string(for: next)) ? .usual(on: next) : nil
    }

    /// The longest tiring run on a date.
    private func tiringRun(on date: Date) -> LegsAfterRun.Cause? {
        let localDate = LocalDate.string(for: date)
        return ran.filter { $0.localDate == localDate && ($0.tiring.map(runs.isTiring) ?? false) }
            .max { ($0.seconds ?? 0) < ($1.seconds ?? 0) }
            .map { run in
                .ran(
                    on: date, metres: run.metres, exerciseID: run.exerciseID,
                    isLong: run.tiring.map(runs.isLong) ?? false)
            }
    }

    private func longRuns(_ cause: LegsAfterRun.Cause) -> Int {
        runs.longRuns(onDayOf: LocalDate.string(for: cause.date))
    }

    // MARK: Where leg day can go

    /// The nearest date in its week that is clear of runs, trades with a workout
    /// that isn't legs or stands free, and puts no new pair of like days side by side.
    private func landing(for legs: Placed, on date: Date) -> Date? {
        let offsets = (1...Self.reach).flatMap { [$0, -$0] }
        let open = offsets.map { adding($0, to: date) }.filter { canLand(legs, on: $0) }
        // As near either way, a trade keeps the week's rest days where they are.
        return open.enumerated().min { left, right in
            let (near, far) = (left.offset / 2, right.offset / 2)
            if near != far { return near < far }
            let (trades, other) = (placed[left.element] != nil, placed[right.element] != nil)
            return trades == other ? left.offset < right.offset : trades
        }?.element
    }

    private func canLand(_ legs: Placed, on date: Date) -> Bool {
        guard date >= today, running.calendar.isInProgram(date), running.calendar.week(of: date) == legs.week,
            !runs.isTired(on: LocalDate.string(for: date))
        else { return false }
        let other = placed[date]
        if let other, other.isDone || other.isChanged || other.week != legs.week || hasLegs(other.day) { return false }
        var after = placed
        guard let from = after.first(where: { $0.value.key == legs.key })?.key else { return false }
        after[from] = other
        after[date] = legs
        return clashes(after).isSubset(of: clashes(placed))
    }

    /// Neighbouring days that train the same muscles hard, by their keys.
    private func clashes(_ week: [Date: Placed]) -> Set<Set<String>> {
        var found: Set<Set<String>> = []
        for (date, first) in week {
            guard let second = week[adding(1, to: date)], share(first.day, second.day) else { continue }
            found.insert([first.key, second.key])
        }
        return found
    }

    /// The same trade on the program's own weekdays, its last day next to its first.
    private func worksEveryWeek(_ legs: ProgramDay, on date: Date, to: Date, with other: ProgramDay?) -> Bool {
        let (from, landing) = (running.calendar.weekday(of: date), running.calendar.weekday(of: to))
        guard legs.weekday == from, other.map({ $0.weekday == landing }) ?? true,
            !running.days.contains(where: { $0.weekday == landing && $0.dayKey != other?.dayKey })
        else { return false }
        let days = LegsAfterRun.trading(legs, to: landing, with: other, in: running.days)
        return weekdayClashes(days).isSubset(of: weekdayClashes(running.days))
    }

    private func weekdayClashes(_ days: [ProgramDay]) -> Set<Set<String>> {
        var found: Set<Set<String>> = []
        for first in days {
            for second in days {
                guard let one = first.weekday, let two = second.weekday, one.number % 7 + 1 == two.number,
                    share(first, second)
                else { continue }
                found.insert([first.dayKey, second.dayKey])
            }
        }
        return found
    }

    private func share(_ first: ProgramDay, _ second: ProgramDay) -> Bool {
        !(muscles[first.dayKey] ?? []).isDisjoint(with: muscles[second.dayKey] ?? [])
    }

    private func hasLegs(_ day: ProgramDay) -> Bool { !(muscles[day.dayKey] ?? []).isDisjoint(with: WeekMoves.legs) }

    private func canCut(_ day: ProgramDay) -> Bool { !LegsAfterRun.lifts(of: day).isEmpty }

    private func adding(_ days: Int, to date: Date) -> Date { running.calendar.adding(days, to: date) }

    private func pegs(from first: Date, run: Date) -> [LegsAfterRun.Peg] {
        (0..<7).map { offset in
            let date = adding(offset, to: first)
            let here = placed[date]
            return LegsAfterRun.Peg(
                date: date, lifts: here?.day.prescriptions.count ?? 0, name: here?.day.name,
                hasLegs: here.map { hasLegs($0.day) } ?? false, isDone: here?.isDone ?? false, hasRun: date == run)
        }
    }
}

extension LegDayPlanner {
    /// On any days the next workout without legs goes first; with none left this week, fewer sets.
    private func offerOnAnyDays() -> LegsAfterRun? {
        let calendar = running.calendar
        let week = calendar.week(of: today)
        guard calendar.isInProgram(today), !lighterWeeks.contains(week),
            // Already lifted today: the next one is a day away.
            !calendar.done(week: week, days: running.days, log: running.log).values.contains(today),
            let cause = cause(for: today)
        else { return nil }
        let toDo = running.toDo(week: week)
        guard let legs = toDo.first, hasLegs(legs),
            !running.changes.contains(where: { $0.dayKey == legs.dayKey && $0.week == week })
        else { return nil }
        var fixes: [LegsAfterRun.Fix] = []
        if let other = toDo.first(where: { !hasLegs($0) }) { fixes.append(.first(other)) }
        if canCut(legs), !fixes.isEmpty || cause.isRun { fixes.append(.fewerSets) }
        guard !fixes.isEmpty else { return nil }
        return LegsAfterRun(
            day: legs, date: today, week: week, today: today, cause: cause, longRuns: longRuns(cause), fixes: fixes,
            pegs: [])
    }
}
