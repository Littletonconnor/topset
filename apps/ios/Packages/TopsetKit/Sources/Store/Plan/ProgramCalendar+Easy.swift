import Contracts
import Foundation
import Training

/// The easy week after more than four weeks away: two sets of each lift, in
/// the place of the week before the one the program goes on from. That week
/// was done before the break, so the easy one is extra and the program ends a
/// week later. A program left in week 1 runs that week easy.
extension ProgramCalendar {
    /// The most sets of a lift in an easy week, and in the first workout after two weeks away.
    public static let easySets = 2

    /// Whether a program week, as it runs or last ran, is an easy one.
    public func isEasy(week: Int) -> Bool {
        guard let run = runs.last(where: { $0.week <= week }) else { return false }
        return run.isEasy && run.week == week
    }

    /// Every easy week the program had.
    var easyWeeks: [DateInterval] {
        runs.filter(\.isEasy).map { run in
            DateInterval(start: run.from, end: calendar.date(byAdding: .day, value: 7, to: run.from) ?? run.from)
        }
    }

    /// The day the easy week started; nil for any other week.
    func easyStart(week: Int) -> Date? { isEasy(week: week) ? firstDate(week: week) : nil }

    /// "Week 3 of 8", or "Easy week".
    public func weekText(_ week: Int) -> String {
        isEasy(week: week) ? String(localized: "Easy week") : String(localized: "Week \(week) of \(weeks)")
    }

    /// The day a program starts with when it is picked up on a date: that day's own, else the next one the week
    /// comes to. On any days, the first.
    public static func comeback(_ days: [ProgramDay], on date: Date, calendar: Calendar = .current) -> ProgramDay? {
        let today = (calendar.component(.weekday, from: date) + 5) % 7
        let dated = days.compactMap { day in day.weekday.map { (day: day, ahead: ($0.number - 1 - today + 7) % 7) } }
        return dated.min { $0.ahead < $1.ahead }?.day ?? days.first
    }

    /// How many of its days a week had done in every run that held it, so an
    /// easy week never takes away the plates of the week it stands in for.
    func mostDone(week: Int, days: [ProgramDay], log: ProgramLog) -> Int {
        let now = done(week: week, days: days, log: log).count
        guard isEasy(week: week) else { return now }
        let first = firstDate(week: week)
        let before = log.own.filter { self.week(of: $0.date) == week && startOfDay($0.date) < first }
        let keys = before.compactMap { workout in
            workout.dayKey ?? days.first { $0.name == workout.name }?.dayKey
        }
        return max(now, Set(keys).intersection(days.map(\.dayKey)).count)
    }
}

extension ProgramDay {
    /// The day with two sets of each lift at most; a lift with one keeps its one.
    var eased: ProgramDay {
        var day = self
        for index in day.prescriptions.indices {
            day.prescriptions[index].sets = min(day.prescriptions[index].sets, ProgramCalendar.easySets)
        }
        return day
    }
}
