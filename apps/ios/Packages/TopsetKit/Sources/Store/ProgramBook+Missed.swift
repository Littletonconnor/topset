import Contracts
import Foundation
import SwiftData
import Training

/// A workout missed this week, and the best thing to do about it.
public struct MissedDay: Equatable, Sendable, Identifiable {
    /// What can be done with it, one answer each.
    public enum Fix: Equatable, Sendable {
        case move(to: Date)
        case join(WeekMoves.Join)
        case skip
    }

    /// One of the choices on the row's sheet.
    public struct Choice: Equatable, Sendable, Identifiable {
        public let fix: Fix
        /// For a move: the workout a day away that trains the same muscles; nil when there is none.
        public let near: ProgramDay?
        /// For a move: the next workout after it that trains the same muscles.
        public let next: ProgramDay?

        public init(fix: Fix, near: ProgramDay?, next: ProgramDay?) {
            self.fix = fix
            self.near = near
            self.next = next
        }

        public var id: String {
            switch fix {
            case .move: "move"
            case .join: "join"
            case .skip: "skip"
            }
        }
    }

    /// One date of the week for the sheet's picture.
    public struct Peg: Equatable, Sendable {
        public let date: Date
        /// The lifts of the workout done or planned there.
        public let lifts: Int
        /// Its name; nil on a day with none.
        public let name: String?
        public let isDone: Bool

        public init(date: Date, lifts: Int, name: String?, isDone: Bool) {
            self.date = date
            self.lifts = lifts
            self.name = name
            self.isDone = isDone
        }
    }

    public let day: ProgramDay
    /// When it was to run.
    public let date: Date
    public let today: Date
    /// The best first, then the rest; the last is always to leave it out.
    public let choices: [Choice]
    public let week: [Peg]

    public init(day: ProgramDay, date: Date, today: Date, choices: [Choice], week: [Peg]) {
        self.day = day
        self.date = date
        self.today = today
        self.choices = choices
        self.week = week
    }

    public var id: String { day.dayKey }
    public var best: Fix { choices.first?.fix ?? .skip }

    /// The day the best answer happens, after which it is no longer worth offering.
    var until: Date {
        switch best {
        case .move(let date): date
        case .join(let join): join.date
        case .skip: today
        }
    }

    /// Every workout missed this week that something can be done about, the
    /// earliest first, worked out off the main actor from what `ProgramBook` read.
    @concurrent
    static func all(
        in running: WorkoutReminderPlan.Running, now: Date, limit: Int?, runs: TiringRuns?
    ) async -> [MissedDay] {
        guard let moves = WeekMoves(running, now: now, limit: limit, runs: runs) else { return [] }
        return moves.missed.compactMap { missed in
            guard moves.best(for: missed.day) != nil else { return nil }
            return MissedDay(
                day: missed.day, date: missed.date, today: moves.today, choices: moves.choices(for: missed.day),
                week: moves.pegs)
        }
    }
}

/// Until when Today's suggestion for each missed workout this week holds, on
/// this phone: once that day has passed the suggestion is gone, answered or not.
struct MissedMemory {
    static let key = "missedDays.until"

    let defaults: UserDefaults

    /// True until the day the last suggestion was for has passed. While it stands, the
    /// day follows the best answer: a free day taken since moves it on.
    func stands(_ day: String, in week: String, until date: Date, today: Date) -> Bool {
        var all = (defaults.dictionary(forKey: Self.key) as? [String: String]) ?? [:]
        let key = "\(week)/\(day)"
        let until = LocalDate.string(for: date)
        guard all[key] != until else { return true }
        if let last = all[key], last < LocalDate.string(for: today) { return false }
        // Only this week's: a week gone by has nothing left to suggest.
        all = all.filter { $0.key.hasPrefix(week + "/") }
        all[key] = until
        defaults.set(all, forKey: Self.key)
        return true
    }
}

extension ProgramBook {
    /// The earliest workout missed this week that something can be done about.
    /// Nothing in a lighter week, after time off, or on any days. Only the
    /// reads run on the main actor.
    public func missedDay(at now: Date = .now, defaults: UserDefaults = .standard) async -> MissedDay? {
        guard let program = activeProgram(), let calendar = program.calendar,
            program.current?.plan.deload?.weeks.contains(calendar.week(of: now)) != true,
            !calendar.isEasy(week: calendar.week(of: now)),
            let running = running(program, now: now), layoff(of: program, at: now) == nil,
            timeOff(of: program, at: now) == nil
        else { return nil }
        let week = "\(program.id)/\(calendar.week(of: now))"
        let limit = Profile(context: context).current()?.sessionMinutes
        let memory = MissedMemory(defaults: defaults)
        return await MissedDay.all(in: running, now: now, limit: limit, runs: tiringRuns(at: now)).first {
            memory.stands($0.day.dayKey, in: week, until: $0.until, today: $0.today)
        }
    }

    /// Where this week's days can go, for the running program.
    public func weekMoves(in program: Program, at now: Date = .now) -> WeekMoves? {
        guard let running = running(program, now: now) else { return nil }
        let limit = Profile(context: context).current()?.sessionMinutes
        return WeekMoves(running, now: now, limit: limit, runs: tiringRuns(at: now))
    }

    /// Does one of them for this week only and gives back the change-log lines
    /// it wrote, for Undo.
    public func fix(_ day: ProgramDay, _ fix: MissedDay.Fix, in program: Program, at now: Date = .now) -> [ChangeEntry]
    {
        let written: [SessionOverride?]
        let kind: String
        switch fix {
        case .move(let date):
            kind = "move"
            written = [changeThisWeek([.moveDay(to: LocalDate.string(for: date))], day: day, in: program, at: now)]
        case .join(let join):
            kind = "join"
            // The day it joins runs its own way; the missed one is no longer waited for.
            let adds = join.lifts.map { AdjustOp.addFromDay(dayKey: day.dayKey, slotKey: $0.slotKey, sets: $0.sets) }
            written = [
                changeThisWeek(adds, day: join.day, in: program, at: now),
                changeThisWeek([.skipDay], day: day, in: program, at: now),
            ]
        case .skip:
            kind = "skip"
            written = [changeThisWeek([.skipDay], day: day, in: program, at: now)]
        }
        Diagnostics.note("program day changed", area: "programs", ["kind": .name(kind)])
        return written.compactMap { $0.flatMap(entry(adding:)) }
    }
}

extension ProgramBook {
    /// Undoes what a day's week changed about when it runs: moved, left out, or
    /// its lifts lent to another day.
    public func putBack(_ day: ProgramDay, in program: Program, week: Int, at now: Date = .now) {
        let own = program.overrides(week: week, dayKey: day.dayKey).filter {
            DatedChange.kind(of: $0.changes) != .changed
        }
        let lent = program.overrides.filter { override in
            override.isActive && override.week == week
                && override.changes.contains {
                    if case .addFromDay(let from, _, _) = $0 { return from == day.dayKey }
                    return false
                }
        }
        for override in own + lent {
            if let entry = entry(adding: override) { undo(entry, at: now) }
        }
    }
}

extension WeekMoves {
    /// Move it, else let its first lifts join the next workout, else nothing.
    func best(for day: ProgramDay) -> MissedDay.Fix? {
        if let date = bestMove(for: day) { return .move(to: date) }
        return bestJoin(for: day).map(MissedDay.Fix.join)
    }

    /// Up to three answers, the best one first and leaving it out last.
    func choices(for day: ProgramDay) -> [MissedDay.Choice] {
        let move = (bestMove(for: day) ?? moves(for: day).first).map { date in
            MissedDay.Choice(
                fix: .move(to: date), near: neighbour(of: date, training: day), next: next(after: date, training: day))
        }
        let join = joins(for: day).first.map { MissedDay.Choice(fix: .join($0), near: nil, next: nil) }
        let moveFirst = bestMove(for: day) != nil
        return (moveFirst ? [move, join] : [join, move]).compactMap { $0 }
            + [MissedDay.Choice(fix: .skip, near: nil, next: nil)]
    }

    /// The first workout after a date this week that trains the same muscles hard.
    private func next(after date: Date, training day: ProgramDay) -> ProgramDay? {
        let muscles = Self.hardMuscles(day)
        let later = days.compactMap { other in runsOn[other.dayKey].map { (other, $0) } }
            .filter { $0.1 > date && !Self.hardMuscles($0.0).isDisjoint(with: muscles) }
        return later.min { $0.1 < $1.1 }?.0
    }

    /// The week's seven dates with what stands on each. A missed workout stands on none.
    var pegs: [MissedDay.Peg] {
        (0..<7).map { offset in
            let date = calendar.adding(offset, to: calendar.firstDate(week: week))
            let here = days.first { runsOn[$0.dayKey] == date && (done[$0.dayKey] != nil || date >= today) }
            return MissedDay.Peg(
                date: date, lifts: here?.prescriptions.count ?? 0, name: here?.name,
                isDone: here.map { done[$0.dayKey] != nil } ?? false)
        }
    }
}
