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
        let next = program.flatMap { nextSession(in: $0, done: trained, now: now, calendar: calendar) }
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

    /// Today's planned day unless it is done, else the next planned day within a week.
    static func nextSession(in program: Program, done: Set<String>, now: Date, calendar: Calendar)
        -> WidgetSnapshot.Session?
    {
        guard let plan = program.current?.plan, let schedule = program.calendar else { return nil }
        for offset in 0..<8 {
            guard let date = calendar.date(byAdding: .day, value: offset, to: now) else { continue }
            let week = schedule.week(of: date)
            let localDate = LocalDate.string(for: date, calendar: calendar)
            guard week >= 1, week <= schedule.weeks, !(offset == 0 && done.contains(localDate)),
                let day = plan.days.first(where: { $0.weekday == schedule.weekday(of: date) })
            else { continue }
            return session(day, on: localDate, week: "Week \(week) of \(schedule.weeks)")
        }
        return nil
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
