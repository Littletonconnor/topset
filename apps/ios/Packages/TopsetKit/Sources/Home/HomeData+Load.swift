import Contracts
import Foundation
import OSLog
import Store
import SwiftData
import Training

/// Reads what Home's widgets draw on a context of its own, off the main
/// actor, so opening Home and every tap stay within their budgets while the
/// e1RM lines and set counts are worked out.
nonisolated extension HomeData {
    /// The 12 weeks of workouts read whole.
    static let window: TimeInterval = 84 * 86_400

    @concurrent
    static func load(from container: ModelContainer, now: Date) async -> HomeData {
        let context = ModelContext(container)
        let window = DateInterval(start: now.addingTimeInterval(-Self.window), end: now.addingTimeInterval(86_400))
        var recent = WorkoutQuery.completed(in: window)
        recent.relationshipKeyPathsForPrefetching = [\.exercises]
        let workouts = read { try context.fetch(recent) } ?? []
        // Every logged set of those workouts in one read, grouped by exercise:
        // walking each exercise's `sets` reads the store once per exercise.
        let sets = read { try context.fetch(WorkoutQuery.sets(in: window)) } ?? []
        var oldest = WorkoutQuery.completed()
        oldest.sortBy = [SortDescriptor(\.startedAt)]
        oldest.fetchLimit = 1
        let monthsWindow = DateInterval(
            start: min(Self.monthsStart(now: now), RecapOffer.readsFrom(now: now) ?? .distantFuture), end: window.end)
        let monthsLiftedOn = read { try context.fetch(WorkoutQuery.completed(in: monthsWindow)).map(\.localDate) } ?? []
        let programs = read { try context.fetch(ProgramQuery.all()) } ?? []
        let active = programs.first { $0.status == .active }
        let firstWorkoutAt = read { try context.fetch(oldest) }?.first?.startedAt
        let stats = read { try context.fetch(FetchDescriptor<ExerciseStats>()) } ?? []
        let recordSets = latestRecord(stats).flatMap { record in
            read { try context.fetch(WorkoutQuery.sets(of: record.exerciseID)) }
        }
        let inputs = Inputs(
            workouts: workouts,
            loggedSets: WorkoutQuery.logged(sets),
            totalWorkouts: read { try context.fetchCount(WorkoutQuery.completed()) } ?? workouts.count,
            loggedHere: read { try context.fetchCount(WorkoutQuery.loggedHere()) } ?? workouts.count,
            firstWorkoutAt: firstWorkoutAt,
            stats: stats,
            program: active,
            health: read { try context.fetch(healthDays(endingOn: now)) } ?? [],
            goals: read { try context.fetch(FetchDescriptor<LifterGoal>()) } ?? [],
            weightGoal: WeightTrailRead.current(in: context, at: now),
            monthsLiftedOn: Set(monthsLiftedOn),
            firstMonth: firstMonth(in: context, now: now, first: firstWorkoutAt, recent: workouts),
            programWorkouts: programWorkouts(active, before: window, in: context),
            recordSets: recordSets ?? [])
        var data = HomeData(inputs, now: now)
        data.readNews(in: context, now: now)
        return data
    }

    /// The running program's workouts, when it began before the 12 weeks read above; nil when those hold them all.
    private static func programWorkouts(
        _ program: Store.Program?, before window: DateInterval, in context: ModelContext
    ) -> [Workout]? {
        guard let first = program?.calendar?.firstDay, first < window.start else { return nil }
        return read { try context.fetch(WorkoutQuery.completed(in: DateInterval(start: first, end: window.end))) }
    }

    /// Read only in the week it is offered; the workouts at hand rule out every other day.
    private static func firstMonth(
        in context: ModelContext, now: Date, first: Date?, recent: [Workout]
    ) -> FirstMonth? {
        guard let first else { return nil }
        let today = LocalDate.string(for: now)
        let lifted = recent.filter { workout in
            workout.exercises.contains { !CardioExercises.isCardio($0.exerciseID) }
        }
        guard
            FirstMonth.mayBeOffered(
                on: today, first: LocalDate.string(for: first), liftingDays: lifted.map(\.localDate)),
            FirstMonth.span(in: context)?.isOffered(on: today) == true
        else { return nil }
        return FirstMonth.read(context)
    }

    /// The first of the month two months before now: where Consistency's
    /// three months begin.
    static func monthsStart(now: Date, calendar: Calendar = .iso) -> Date {
        let anchor = calendar.date(byAdding: .month, value: -MonthChallenge.monthsCounted, to: now) ?? now
        return calendar.dateInterval(of: .month, for: anchor)?.start ?? anchor
    }

    /// One read, or nil after reporting why it failed: Home then shows that
    /// widget's empty state rather than nothing at all.
    static func read<T>(_ fetch: () throws -> T) -> T? {
        do {
            return try fetch()
        } catch {
            Logger(subsystem: "app.topset.Topset", category: "home")
                .error("Could not read Home's data: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "home.load")
            return nil
        }
    }

    /// The last 90 days of sleep, HRV and weigh-ins, typed or from Apple Health.
    static func healthDays(endingOn date: Date) -> FetchDescriptor<BodyMetric> {
        let start = LocalDate.string(for: date.addingTimeInterval(-90 * 86_400))
        return FetchDescriptor(
            predicate: #Predicate { $0.localDate >= start && $0.deletedAt == nil },
            sortBy: [SortDescriptor(\.localDate)])
    }

    /// The health day changed last, deleted ones included. Every save stamps its
    /// rows, so this one row moves whenever `healthDays` would, and Home draws
    /// without reading 90 days of them.
    static func latestHealth() -> FetchDescriptor<BodyMetric> {
        var descriptor = FetchDescriptor<BodyMetric>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return descriptor
    }
}
