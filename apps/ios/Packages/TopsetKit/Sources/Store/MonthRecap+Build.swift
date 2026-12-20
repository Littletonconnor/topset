import Foundation
import SwiftData
import Training

extension MonthRecap {
    /// How far back a lift's earlier days are read: a new best is the best
    /// in six months, as on the Friends tab.
    static let historyDays = 182
    /// "The 3 months before", for the lifts that moved.
    static let beforeDays = 91

    /// The month that starts at `month`, read from the phone's database in
    /// three fetches: this month's workouts, last month's, and six months of sets.
    public static func build(_ context: ModelContext, month: Date, calendar: Calendar = .iso) -> MonthRecap {
        let start = calendar.startOfDay(for: month)
        let end = calendar.date(byAdding: .month, value: 1, to: start) ?? start
        let previous = calendar.date(byAdding: .month, value: -1, to: start) ?? start
        let history = calendar.date(byAdding: .day, value: -historyDays, to: start) ?? start
        let since = calendar.date(byAdding: .day, value: -beforeDays, to: start) ?? start
        let workouts = (try? context.fetch(WorkoutQuery.completed(in: DateInterval(start: start, end: end)))) ?? []
        let before = (try? context.fetch(WorkoutQuery.completed(in: DateInterval(start: previous, end: start)))) ?? []
        let sets = ((try? context.fetch(WorkoutQuery.sets(in: DateInterval(start: history, end: end)))) ?? [])
            .filter { $0.isLogged && $0.type.isWork && $0.exercise?.workout?.status == .completed }
        let days = Dictionary(grouping: sets) { set in
            "\(set.exercise?.exerciseID ?? ""):\(set.exercise?.workout?.localDate ?? "")"
        }
        .compactMap { _, group -> Day? in
            guard let exercise = group.first?.exercise, let workout = exercise.workout else { return nil }
            return Day(exerciseID: exercise.exerciseID, localDate: workout.localDate, sets: group.map(\.input))
        }
        let progress = progress(
            days, from: LocalDate.string(for: start, calendar: calendar),
            since: LocalDate.string(for: since, calendar: calendar))
        let inMonth = sets.filter { ($0.exercise?.workout?.startedAt).map { $0 >= start } ?? false }
        return MonthRecap(
            month: start, days: Set(workouts.map(\.localDate)).count, daysBefore: Set(before.map(\.localDate)).count,
            workouts: workouts.count, sets: inMonth.count, newBests: progress.newBests, lifts: progress.lifts)
    }
}

/// Builds a month's recap off the main actor: six months of sets, grouped
/// and turned into est. maxes, is too much for a push's first frame.
@ModelActor
public actor MonthRecapReader {
    public func build(month: Date) -> MonthRecap {
        MonthRecap.build(modelContext, month: month)
    }
}
