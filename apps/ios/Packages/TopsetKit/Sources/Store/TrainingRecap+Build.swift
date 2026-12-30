import Foundation
import SwiftData
import Training

extension TrainingRecap {
    /// How far back a lift's earlier days are read: a new best is the best
    /// in six months, as on the Friends tab.
    static let historyDays = 182
    /// "The 3 months before", for the lifts that moved.
    static let beforeDays = 91

    /// A finished month or year, read from the phone's database in three
    /// fetches: its workouts, those of the period before, and its sets with
    /// the six months before them.
    public static func build(
        _ context: ModelContext, period: RecapPeriod, calendar: Calendar = .iso
    ) -> TrainingRecap {
        let whole = period.interval(calendar: calendar)
        let start = whole.start
        let end = whole.end
        let previous = period.previousStart(calendar: calendar)
        let history = calendar.date(byAdding: .day, value: -historyDays, to: start) ?? start
        let since = calendar.date(byAdding: .day, value: -beforeDays, to: start) ?? start
        let baseline: Baseline =
            switch period {
            case .month: .since(LocalDate.string(for: since, calendar: calendar))
            case .year: .firstWeeks
            }
        let workouts = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: whole)) } ?? []
        let before =
            Diagnostics.attempt {
                try context.fetch(WorkoutQuery.completed(in: DateInterval(start: previous, end: start)))
            } ?? []
        let sets = workSets(context, in: DateInterval(start: history, end: end))
        let days = days(sets)
        let progress = progress(days, from: LocalDate.string(for: start, calendar: calendar), against: baseline)
        let bestOn = Set(bestsByDay(days, from: LocalDate.string(for: start, calendar: calendar)).keys)
        let trainedOn = Set(workouts.map(\.localDate))
        return TrainingRecap(
            period: period, days: trainedOn.count, daysBefore: Set(before.map(\.localDate)).count,
            parts: parts(of: period, trainedOn: trainedOn, bestOn: bestOn, calendar: calendar),
            workouts: workouts.count, newBests: progress.newBests, lifts: progress.lifts)
    }
}

extension TrainingRecap {
    /// The working sets logged in finished workouts, in one read.
    static func workSets(_ context: ModelContext, in interval: DateInterval) -> [WorkoutSet] {
        // Held in the context, so asking each set for its lift and workout below reads nothing more: one by one that
        // was hundreds of reads for six months.
        var finished = WorkoutQuery.completed(in: interval)
        finished.relationshipKeyPathsForPrefetching = [\.exercises]
        let workouts = Diagnostics.attempt { try context.fetch(finished) } ?? []
        return withExtendedLifetime(workouts) {
            (Diagnostics.attempt { try context.fetch(WorkoutQuery.sets(in: interval)) } ?? [])
                .filter { $0.isLogged && $0.type.isWork && $0.exercise?.workout?.status == .completed }
        }
    }

    /// Those sets as each lift's days.
    static func days(_ sets: [WorkoutSet]) -> [Day] {
        Dictionary(grouping: sets) { set in
            "\(set.exercise?.exerciseID ?? ""):\(set.exercise?.workout?.localDate ?? "")"
        }
        .compactMap { _, group in
            guard let exercise = group.first?.exercise, let workout = exercise.workout else { return nil }
            return Day(exerciseID: exercise.exerciseID, localDate: workout.localDate, sets: group.counted)
        }
    }
}

/// Builds a recap off the main actor: months of sets, grouped
/// and turned into est. maxes, are too much for a push's first frame.
public actor TrainingRecapReader {
    let modelContainer: ModelContainer
    /// Made on first use, so off the main thread.
    lazy var ownContext = ModelContext(modelContainer)

    public init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
    }

    public func build(_ period: RecapPeriod) -> TrainingRecap {
        TrainingRecap.build(ownContext, period: period)
    }
}
