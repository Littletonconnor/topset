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
    public static func snapshot(in context: ModelContext, now: Date = .now, calendar: Calendar = .iso)
        -> WidgetSnapshot
    {
        let program = (try? context.fetch(ProgramQuery.all()))?.first { $0.status == .active }
        let week = WeekDays(containing: now, calendar: calendar)
        let thisWeek = (try? context.fetch(WorkoutQuery.completed(in: week.interval))) ?? []
        let since = now.addingTimeInterval(-Double(LiftTrends.historyDays) * 86_400)
        let recent = (try? context.fetch(WorkoutQuery.completed(in: DateInterval(start: since, end: now)))) ?? []
        let trained = Set(thisWeek.map(\.localDate))
        let today = LocalDate.string(for: now, calendar: calendar)
        let twoWeeks = DateInterval(start: now.addingTimeInterval(-14 * 86_400), end: now.addingTimeInterval(86_400))
        let logged = ((try? context.fetch(WorkoutQuery.completed(in: twoWeeks))) ?? []).map { LoggedDay($0) }
        let next = program.flatMap { nextSession(in: $0, logged: logged, now: now, calendar: calendar) }
        return WidgetSnapshot(
            writtenAt: now,
            next: next,
            week: WidgetSnapshot.Week(
                done: thisWeek.count,
                target: program?.current?.plan.days.filter { $0.weekday != nil }.count,
                trained: week.days.map { trained.contains(WeekDays.key($0.date, calendar: calendar)) },
                planned: program.map { planned($0, on: week.days.map(\.date)) } ?? [],
                start: week.interval.start,
                next: next.map { nextText($0, today: today, calendar: calendar) }
            ),
            lifts: LiftTrends.lifts(from: recent, now: now),
            running: (try? context.fetch(WorkoutQuery.inProgress()))?.first.map(running),
            doneToday: thisWeek.filter { $0.localDate == today }.max { $0.startedAt < $1.startedAt }.map(done),
            finishedProgram: program.flatMap { finished($0, now: now) }
        )
    }

    /// Today's planned day unless it is done this program week, else the next
    /// planned day not yet done, as Home and Programs pick it.
    static func nextSession(in program: Program, logged: [LoggedDay], now: Date, calendar: Calendar)
        -> WidgetSnapshot.Session?
    {
        guard let plan = program.current?.plan, let schedule = program.calendar,
            let next = schedule.upNext(plan.days, log: ProgramLog(programID: program.id, logged: logged), from: now)
        else { return nil }
        let week = schedule.week(of: next.date)
        return session(
            next.day, on: LocalDate.string(for: next.date, calendar: calendar),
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
