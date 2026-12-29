import Contracts
import Foundation

/// A finished workout as the program week reads it: when it was, which
/// program and day it was, and its name for workouts that carry no day.
public struct LoggedDay: Sendable, Equatable {
    public let date: Date
    public let programID: String?
    public let dayKey: String?
    public let name: String

    public init(date: Date, programID: String?, dayKey: String?, name: String) {
        self.date = date
        self.programID = programID
        self.dayKey = dayKey
        self.name = name
    }

    public init(_ workout: Workout) {
        self.init(date: workout.startedAt, programID: workout.programID, dayKey: workout.dayKey, name: workout.name)
    }
}

/// One program's finished workouts, as its weeks read them. Workouts from
/// another program never count.
public struct ProgramLog: Sendable, Equatable {
    public let programID: String
    public let logged: [LoggedDay]

    public init(programID: String, logged: [LoggedDay]) {
        self.programID = programID
        self.logged = logged
    }

    public init(programID: String, workouts: [Workout]) {
        self.init(programID: programID, logged: workouts.map { LoggedDay($0) })
    }

    /// The workouts that can be this program's: its own, and ones that name no program.
    var own: [LoggedDay] {
        logged.filter { $0.programID == nil || $0.programID == programID }
    }
}

extension ProgramCalendar {
    /// The days done in a program week, by day key, with the date each was
    /// done. A day counts once a workout of it falls anywhere in that week, so
    /// a day done early or late still counts, and the same rule the server's
    /// adherence uses. A workout started from the program names its day; one
    /// that names none matches a day by name. A week picked up again after a
    /// stop starts over: only its days since it resumed count.
    public func done(week: Int, days: [ProgramDay], log: ProgramLog) -> [String: Date] {
        var done: [String: Date] = [:]
        let first = firstDate(week: week)
        for workout in log.own.sorted(by: { $0.date < $1.date })
        where self.week(of: workout.date) == week && startOfDay(workout.date) >= first {
            let day =
                workout.dayKey.flatMap { key in days.first { $0.dayKey == key } }
                ?? (workout.dayKey == nil ? days.first(where: { $0.name == workout.name }) : nil)
            guard let day, done[day.dayKey] == nil else { continue }
            done[day.dayKey] = startOfDay(workout.date)
        }
        return done
    }

    /// How many of its days each week had done, week 1 first.
    public func doneByWeek(days: [ProgramDay], log: ProgramLog) -> [Int] {
        guard weeks > 0 else { return [] }
        // Each workout's week is worked out once, not once for every week.
        let byWeek = Dictionary(grouping: log.own) { week(of: $0.date) }
        return (1...weeks).map { week in
            mostDone(week: week, days: days, log: ProgramLog(programID: log.programID, logged: byWeek[week] ?? []))
        }
    }

    /// How many of its days each week had done with a new best, week 1 first.
    /// - Parameter bests: "2026-12-22" for each day with one.
    public func bestByWeek(days: [ProgramDay], log: ProgramLog, bests: Set<String>) -> [Int] {
        guard weeks > 0 else { return [] }
        let had = log.own.filter { bests.contains(LocalDate.string(for: $0.date)) }
        return doneByWeek(days: days, log: ProgramLog(programID: log.programID, logged: had))
    }

    /// The next planned day still to do, from a date on: that day's own day
    /// unless it is done in its week, else the next planned day not yet done
    /// in its week. Before the program starts, its first day. Nil once the
    /// program has no days left.
    public func upNext(_ days: [ProgramDay], log: ProgramLog, from date: Date) -> (day: ProgramDay, date: Date)? {
        if Self.runsOnAnyDays(days) { return nextInOrder(days, log: log, from: date) }
        let first = max(startOfDay(date), firstDay)
        var doneIn: [Int: [String: Date]] = [:]
        for offset in 0..<14 {
            guard let date = calendar.date(byAdding: .day, value: offset, to: first) else { continue }
            let week = self.week(of: date)
            guard week <= weeks else { return nil }
            let done = doneIn[week] ?? self.done(week: week, days: days, log: log)
            doneIn[week] = done
            let weekday = self.weekday(of: date)
            if let day = days.first(where: { $0.weekday == weekday }), done[day.dayKey] == nil { return (day, date) }
        }
        return nil
    }

    /// On any days: the first day of this program week, in order, that isn't
    /// done, due on the date asked about; once every day is done, next week's
    /// first day, due when that week starts. Nil once the program is over.
    func nextInOrder(_ days: [ProgramDay], log: ProgramLog, from date: Date) -> (day: ProgramDay, date: Date)? {
        let from = max(startOfDay(date), firstDay)
        let week = self.week(of: from)
        for candidate in [week, week + 1] where candidate <= weeks {
            let done = self.done(week: candidate, days: days, log: log)
            guard let day = days.first(where: { done[$0.dayKey] == nil }) else { continue }
            return (day, candidate == week ? from : firstDate(week: candidate))
        }
        return nil
    }

    /// The day's place in an any-days week: 1 for the first, "Day 3 of 4".
    public static func position(of day: ProgramDay, in days: [ProgramDay]) -> Int {
        (days.firstIndex { $0.dayKey == day.dayKey } ?? 0) + 1
    }

    /// The start of the day a date falls on, in this program's calendar.
    public func startOfDay(_ date: Date) -> Date {
        calendar.startOfDay(for: date)
    }

    /// The first logged workout of this program before its first day, if any:
    /// a planned day done early starts the program on that day.
    public func earlyStart(log: ProgramLog) -> Date? {
        log.logged.filter { $0.programID == log.programID && startOfDay($0.date) < firstDay }.map(\.date).min()
            .map(startOfDay)
    }
}
