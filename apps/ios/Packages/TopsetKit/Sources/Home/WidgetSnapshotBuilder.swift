import Activities
import Contracts
import Foundation
import Store
import SwiftData
import Training

/// Builds what the widgets show from the phone's database: the sessions of
/// the next two weeks, this week, and the lifts with their trends. `AppFeature` writes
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
        // A run fills its day's circle, but the program's days are lifting days, as on Today.
        let lifting = thisWeek.filter(\.hasLift)
        let plates = Self.plates(lifting)
        let today = LocalDate.string(for: now, calendar: calendar)
        // Two weeks reach back past the start of any program week.
        let twoWeeks = DateInterval(start: now.addingTimeInterval(-14 * 86_400), end: now)
        let logged = (Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: twoWeeks)) } ?? []).map {
            LoggedDay($0)
        }
        let sessions = Self.sessions(
            in: ProgramBook(context: context), running: program, logged: logged, now: now)
        let finished = program.flatMap { Self.finished($0, now: now) }
        return WidgetSnapshot(
            writtenAt: now,
            next: sessions.first,
            later: Array(sessions.dropFirst()),
            week: WidgetSnapshot.Week(
                done: plates.count,
                target: program.flatMap { target($0, weekOf: week.interval.start) },
                trained: week.days.map { trained.contains(WeekDays.key($0.date, calendar: calendar)) },
                planned: program.map { planned($0, on: week.days.map(\.date)) } ?? [],
                start: week.interval.start,
                next: sessions.first.map { nextText($0, today: today, calendar: calendar) },
                plates: plates
            ),
            lifts: lifts,
            running: Diagnostics.attempt { try context.fetch(WorkoutQuery.inProgress()) }?.first.map(running),
            doneToday: lifting.filter { $0.localDate == today }.max { $0.startedAt < $1.startedAt }.map(done),
            finishedProgram: finished?.name,
            finishedOn: finished?.on
        )
    }

    /// One plate a day, named after the day's last workout.
    static func plates(_ workouts: [Workout]) -> [String] {
        let byDay = Dictionary(grouping: workouts, by: \.localDate)
        return byDay.keys.sorted().compactMap { day in byDay[day]?.max { $0.startedAt < $1.startedAt }?.name }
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
            minutes: ShortWorkout.wholeMinutes(day))
    }
}
