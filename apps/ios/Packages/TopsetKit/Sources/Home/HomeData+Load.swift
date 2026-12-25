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
    @concurrent
    static func load(from container: ModelContainer, now: Date) async -> HomeData {
        let context = ModelContext(container)
        let window = DateInterval(start: now.addingTimeInterval(-84 * 86_400), end: now.addingTimeInterval(86_400))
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
        let inputs = Inputs(
            workouts: workouts,
            loggedSets: Self.logged(sets),
            totalWorkouts: read { try context.fetchCount(WorkoutQuery.completed()) } ?? workouts.count,
            firstWorkoutAt: read { try context.fetch(oldest) }?.first?.startedAt,
            stats: read { try context.fetch(FetchDescriptor<ExerciseStats>()) } ?? [],
            program: programs.first { $0.status == .active },
            health: read { try context.fetch(healthDays(endingOn: now)) } ?? [],
            goals: read { try context.fetch(FetchDescriptor<LifterGoal>()) } ?? [],
            monthsLiftedOn: Set(monthsLiftedOn), firstMonth: firstMonth(in: context, now: now))
        return HomeData(inputs, now: now)
    }

    /// Only in its own week, so every other day reads no more than the days trained.
    private static func firstMonth(in context: ModelContext, now: Date) -> FirstMonth? {
        guard FirstMonth.span(in: context)?.isOffered(on: LocalDate.string(for: now)) == true else { return nil }
        return FirstMonth.read(context)
    }

    /// Logged sets by the exercise they belong to, in planned order.
    static func logged(_ sets: [WorkoutSet]) -> [PersistentIdentifier: [WorkoutSet]] {
        var grouped: [PersistentIdentifier: [WorkoutSet]] = [:]
        for set in sets where set.isLogged {
            guard let exercise = set.exercise?.persistentModelID else { continue }
            grouped[exercise, default: []].append(set)
        }
        return grouped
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
}
