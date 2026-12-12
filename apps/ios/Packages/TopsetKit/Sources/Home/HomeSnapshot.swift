import Contracts
import Foundation
import Store
import Training

/// Everything Home works out from the program and this week's workouts,
/// made once when they change and kept in state, so `body` only reads.
struct HomeSnapshot {
    var hasPlan = false
    var today = HomeToday.noProgram
    var tally: WeekTally?
    /// "2026-12-14" for each day with a finished workout.
    var trainedOn: Set<String> = []
    /// Weekdays the program trains, 1 for Monday.
    var planned: Set<Int>?
    var setsToday = 0
    /// "14 – 20 Dec", under This week.
    var weekRange = ""
    /// "Monday", for the Up next eyebrow.
    var weekday = ""

    init() {}

    init(program: Program?, thisWeek: [Workout], now: Date) {
        let plan = program?.current?.plan
        let date = LocalDate.string(for: now)
        let done = thisWeek.filter { $0.localDate == date }.reversed()
        hasPlan = plan != nil
        today = HomeToday.resolve(program: plan, calendar: program?.calendar, doneToday: done.map(\.name), now: now)
        tally = plan != nil || !thisWeek.isEmpty ? WeekTally(thisWeek, program: plan) : nil
        trainedOn = Set(thisWeek.map(\.localDate))
        planned = plan.map { Set($0.days.compactMap { $0.weekday?.number }) }
        let week = WeekDays(containing: now).interval
        let end = week.end.addingTimeInterval(-1)
        weekRange = "\(week.start.formatted(.dateTime.day())) – \(end.formatted(.dateTime.day().month(.abbreviated)))"
        weekday = now.formatted(.dateTime.weekday(.wide))
        setsToday = done.reduce(0) { total, workout in
            total + workout.exercises.reduce(0) { $0 + $1.sets.count { $0.isLogged && $0.type == .working } }
        }
    }

    /// Changes whenever a workout this week or the active program does.
    static func key(programs: [Program], thisWeek: [Workout]) -> [String] {
        thisWeek.map { "\($0.id):\($0.rev)" }
            + programs.filter { $0.status == .active }.map { "\($0.id):\($0.current?.number ?? 0)" }
    }
}
