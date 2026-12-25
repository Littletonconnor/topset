import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// Everything Home works out from the program and this week's workouts,
/// made once when they change and kept in state, so `body` only reads.
struct HomeSnapshot {
    var hasPlan = false
    var today = HomeToday.noProgram
    /// Today's session as this week changed it: "Lighter day · Claude: Zero
    /// sleep", "Moved from Thursday". Nil when it runs as planned.
    var todayNote: String?
    var tally: WeekTally?
    /// "2026-12-14" for each day with a finished workout.
    var trainedOn: Set<String> = []
    /// Weekdays the program trains, 1 for Monday.
    var planned: Set<Int>?
    var setsToday = 0
    /// "Dec 14 – 20", under This week.
    var weekRange = ""
    /// "Monday", for the Up next eyebrow.
    var weekday = ""

    init() {}

    /// - Parameters:
    ///   - recent: finished workouts reaching back at least a week, so a
    ///     program day done early or late in its week still counts.
    ///   - changes: the program's dated changes this week and next.
    ///   - offers: a break the lifter is coming back from, or a workout to do again.
    init(
        program: Program?, thisWeek: [Workout], recent: [Workout], now: Date, changes: [DatedChange] = [],
        offers: (layoff: Layoff?, again: NextAgain?) = (nil, nil)
    ) {
        let plan = program?.current?.plan
        let date = LocalDate.string(for: now)
        let done = thisWeek.filter { $0.localDate == date }.reversed()
        hasPlan = plan != nil
        let log = ProgramLog(programID: program?.id ?? "", workouts: recent)
        today = HomeToday.resolve(
            program: plan, calendar: program?.calendar, log: log,
            at: HomeToday.Moment(now: now, changes: changes, layoff: offers.layoff, again: offers.again))
        todayNote = Self.note(for: today, changes: changes, week: program?.calendar?.week(of: now))
        tally = plan != nil || !thisWeek.isEmpty ? WeekTally(thisWeek, program: plan) : nil
        trainedOn = Set(thisWeek.map(\.localDate))
        planned = plan.map { Set($0.days.compactMap { $0.weekday?.number }) }
        let week = WeekDays(containing: now).interval
        let end = week.end.addingTimeInterval(-1)
        weekRange = DateRangeText.days(from: week.start, to: end)
        weekday = now.formatted(.dateTime.weekday(.wide))
        setsToday = done.reduce(0) { total, workout in
            total + workout.exercises.reduce(0) { $0 + $1.sets.count { $0.isLogged && $0.type == .working } }
        }
    }

    /// What changed about the day Home offers today, with why.
    static func note(for today: HomeToday, changes: [DatedChange], week: Int?) -> String? {
        let day: ProgramDay
        switch today {
        case .today(let todays, _), .upNext(let todays, _, _): day = todays
        default: return nil
        }
        guard let change = changes.first(where: { $0.week == week && $0.dayKey == day.dayKey }) else { return nil }
        let what: String
        switch change.kind {
        case .rest: return nil
        case .moved:
            guard let planned = change.plannedOn else { return change.reasonLine }
            what = String(localized: "Moved from \(planned.formatted(.dateTime.weekday(.wide)))")
        // Lifts that joined from a missed day each say so in the list.
        case .changed where change.onlyAdds: return change.reasonLine
        case .changed: what = change.summary
        }
        return [what, change.reasonLine].compactMap { $0 }.joined(separator: " · ")
    }

    /// Changes whenever a workout this week or the active program does.
    static func key(programs: [Program], thisWeek: [Workout]) -> [String] {
        thisWeek.map { "\($0.id):\($0.rev)" }
            + programs.filter { $0.status == .active }.map { "\($0.id):\($0.current?.number ?? 0):\($0.startedOn)" }
    }
}
