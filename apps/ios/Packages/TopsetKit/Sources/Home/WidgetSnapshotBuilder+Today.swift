import Activities
import Contracts
import Foundation
import Store
import Training

/// The parts of the snapshot that follow the day: the workout running now,
/// the one done today, the week's planned days, and a finished program.
extension WidgetSnapshotBuilder {
    static func running(_ workout: Workout) -> WidgetSnapshot.Running {
        let exercises = workout.orderedExercises
        let sets = exercises.flatMap(\.orderedSets)
        let next = sets.first(where: \.isToDo)
        let working = next?.exercise?.orderedSets.filter { $0.type.isWork } ?? []
        let setText: String? = next.map { set in
            if set.type == .mini { return "Mini set" }
            if set.type == .drop { return "Drop set" }
            guard set.type != .warmup, let index = working.firstIndex(where: { $0.id == set.id }) else {
                return "Warm-up"
            }
            return "Set \(index + 1) of \(working.count)"
        }
        return WidgetSnapshot.Running(
            name: workout.name, startedAt: workout.startedAt, setsDone: sets.count(where: \.isLogged),
            setsTotal: sets.count { !$0.isPassed }, exerciseID: next?.exercise?.exerciseID,
            exercise: next?.exercise?.name,
            setText: setText, figure: next.map { figure(loadLb: $0.loadLb, reps: $0.reps) })
    }

    static func done(_ workout: Workout) -> WidgetSnapshot.Done {
        let figures = WorkoutQuery.figures(of: workout)
        let minutes = figures.durationSeconds / 60
        let sets = figures.workingSets == 1 ? "1 set" : "\(figures.workingSets) sets"
        let logged = workout.exercises.flatMap(\.sets).filter { $0.isLogged && $0.type.isWork }
        let top = logged.filter { ($0.loadLb ?? 0) > 0 && ($0.reps ?? 0) > 0 }.max { lhs, rhs in
            lhs.loadLb == rhs.loadLb ? (lhs.reps ?? 0) < (rhs.reps ?? 0) : (lhs.loadLb ?? 0) < (rhs.loadLb ?? 0)
        }
        return WidgetSnapshot.Done(
            name: workout.name, detail: minutes > 0 ? "\(sets) · \(minutes) min" : sets,
            topSet: top.map { figure(loadLb: $0.loadLb, reps: $0.reps) }, localDate: workout.localDate)
    }

    /// The program's days a week; nil in a week it was over before.
    static func target(_ program: Program, weekOf start: Date) -> Int? {
        if let schedule = program.calendar, schedule.week(of: start) > schedule.weeks { return nil }
        return program.current?.plan.days.count
    }

    /// One flag per day: the program has a workout that weekday, within its weeks.
    static func planned(_ program: Program, on days: [Date]) -> [Bool] {
        guard let plan = program.current?.plan, let schedule = program.calendar else { return [] }
        return days.map { date in
            let week = schedule.week(of: date)
            return week >= 1 && week <= schedule.weeks
                && plan.days.contains { $0.weekday == schedule.weekday(of: date) }
        }
    }

    /// "Deadlift today", "Upper on Friday".
    static func nextText(_ session: WidgetSnapshot.Session, today: String, calendar: Calendar) -> String {
        let parts = session.localDate.split(separator: "-").compactMap { Int($0) }
        guard session.localDate != today, parts.count == 3,
            let date = calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
        else { return "\(session.name) today" }
        return "\(session.name) on \(date.formatted(.dateTime.weekday(.wide)))"
    }

    /// The program's name and the first day after its last week, when that is
    /// behind it or within the two weeks the snapshot covers.
    static func finished(_ program: Program, now: Date) -> (name: String, on: String)? {
        guard let schedule = program.calendar else { return nil }
        let over = (0..<daysAhead).lazy.compactMap { Calendar.current.date(byAdding: .day, value: $0, to: now) }
            .first { schedule.week(of: $0) > schedule.weeks }
        return over.map { (program.name, LocalDate.string(for: $0)) }
    }

    /// "315 × 5", "– × 5" before a weight, "12 reps" without one.
    static func figure(loadLb: Double?, reps: Int?) -> String {
        let count = reps.map(String.init) ?? "–"
        guard let loadLb, loadLb > 0 else { return reps == 1 ? "1 rep" : "\(count) reps" }
        return "\(loadText(loadLb)) × \(count)"
    }
}
