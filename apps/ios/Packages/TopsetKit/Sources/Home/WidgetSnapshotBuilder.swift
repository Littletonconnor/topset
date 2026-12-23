import Activities
import Contracts
import Foundation
import Store
import SwiftData
import Training

/// Builds what the widgets show from the phone's database: the next planned
/// session, this week, and the lifts with their trends. `AppFeature` writes
/// the result after workouts change and when the app leaves the screen.
public enum WidgetSnapshotBuilder {
    /// The lifts and their six-month trends, read off the main actor.
    public static func lifts(in container: ModelContainer, now: Date = .now) async -> [WidgetSnapshot.Lift] {
        await LiftTrends.load(from: container, now: now)
    }

    /// Everything else, from the last two weeks alone, so it is short enough for the main actor.
    public static func snapshot(
        in context: ModelContext, lifts: [WidgetSnapshot.Lift], now: Date = .now, calendar: Calendar = .iso
    ) -> WidgetSnapshot {
        let program = Diagnostics.attempt { try context.fetch(ProgramQuery.all()) }?.first { $0.status == .active }
        let week = WeekDays(containing: now, calendar: calendar)
        let thisWeek = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: week.interval)) } ?? []
        let trained = Set(thisWeek.map(\.localDate))
        let today = LocalDate.string(for: now, calendar: calendar)
        // Two weeks reach back past the start of any program week.
        let twoWeeks = DateInterval(start: now.addingTimeInterval(-14 * 86_400), end: now)
        let logged = (Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: twoWeeks)) } ?? []).map {
            LoggedDay($0)
        }
        let next = program.flatMap { nextSession(in: $0, logged: logged, now: now, calendar: calendar) }
        return WidgetSnapshot(
            writtenAt: now,
            next: next,
            week: WidgetSnapshot.Week(
                done: thisWeek.count,
                target: program?.current?.plan.days.count,
                trained: week.days.map { trained.contains(WeekDays.key($0.date, calendar: calendar)) },
                planned: program.map { planned($0, on: week.days.map(\.date)) } ?? [],
                start: week.interval.start,
                next: next.map { nextText($0, today: today, calendar: calendar) },
                plates: plates(thisWeek)
            ),
            lifts: lifts,
            running: Diagnostics.attempt { try context.fetch(WorkoutQuery.inProgress()) }?.first.map(running),
            doneToday: thisWeek.filter { $0.localDate == today }.max { $0.startedAt < $1.startedAt }.map(done),
            finishedProgram: program.flatMap { finished($0, now: now) }
        )
    }

    /// One plate a day, named after the day's last workout.
    static func plates(_ workouts: [Workout]) -> [String] {
        let byDay = Dictionary(grouping: workouts, by: \.localDate)
        return byDay.keys.sorted().compactMap { day in byDay[day]?.max { $0.startedAt < $1.startedAt }?.name }
    }

    /// Today's planned day unless it is done this program week, else the next
    /// planned day not yet done, as Home and Programs pick it: a day moved or
    /// rested this week counts as it was changed, and each lift shows the
    /// load its workout opens with.
    static func nextSession(in program: Program, logged: [LoggedDay], now: Date, calendar: Calendar)
        -> WidgetSnapshot.Session?
    {
        guard let plan = program.current?.plan, let schedule = program.calendar, let context = program.modelContext
        else { return nil }
        let book = ProgramBook(context: context)
        let ahead = Calendar.current.date(byAdding: .day, value: 14, to: now) ?? now
        let moment = HomeToday.Moment(now: now, changes: book.datedChanges(in: program, from: now, to: ahead))
        let log = ProgramLog(programID: program.id, logged: logged)
        guard let next = HomeToday.upNext(plan.days, calendar: schedule, log: log, at: moment) else { return nil }
        let week = schedule.week(of: next.date)
        return session(
            book.opening(next.day, in: program, on: next.date).day,
            on: LocalDate.string(for: next.date, calendar: calendar),
            week: "Week \(week) of \(schedule.weeks)")
    }

    static func session(_ day: ProgramDay, on localDate: String, week: String?) -> WidgetSnapshot.Session {
        let exercises = day.prescriptions.map { prescription in
            WidgetSnapshot.Session.Exercise(
                id: prescription.exerciseID,
                name: Catalog.exercise(prescription.exerciseID)?.name ?? prescription.exerciseID,
                target: PlanText.setsAndReps(prescription),
                load: PlanText.load(prescription)
            )
        }
        let count = day.prescriptions.count
        let detail = "\(count) exercise\(count == 1 ? "" : "s") · \(PlanText.sets(in: day)) sets"
        return WidgetSnapshot.Session(
            name: day.name, localDate: localDate, detail: detail, week: week, exercises: exercises,
            minutes: PlanText.minutes(day, defaultRest: { Catalog.defaultRest($0) }))
    }
}
