import Foundation
import SwiftData
import Training

/// What Home and Program › Reports read: the AI's saved reports and the
/// weeks worked out on the phone.
public enum ReportQuery {
    /// Every saved report, newest first.
    public static func all() -> FetchDescriptor<SavedReport> {
        FetchDescriptor(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
    }

    /// The newest report the lifter hasn't opened, for Home's card.
    public static func unseen() -> FetchDescriptor<SavedReport> {
        var descriptor = FetchDescriptor<SavedReport>(
            predicate: #Predicate { $0.seenAt == nil }, sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return descriptor
    }

    public static func report(id: String) -> FetchDescriptor<SavedReport> {
        var descriptor = FetchDescriptor<SavedReport>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return descriptor
    }

    /// Opening a report takes its card off Home.
    @MainActor
    public static func markSeen(_ report: SavedReport, in context: ModelContext, at date: Date = .now) {
        guard report.seenAt == nil else { return }
        report.seenAt = date
        try? context.save()
    }

    /// Finished weeks, newest first, with each week's AI check-in when there is one.
    @MainActor
    public static func weeks(in context: ModelContext, now: Date = .now) -> [WeekReport] {
        let workouts = ((try? context.fetch(WorkoutQuery.completed())) ?? [])
            .map { (startedAt: $0.startedAt, figures: WorkoutQuery.figures(of: $0)) }
        let checkIns = ((try? context.fetch(all())) ?? []).filter { $0.kind == .weekly }
            .map { (id: $0.id, from: $0.periodFrom, headline: $0.headline) }
        return WeekReport.weeks(workouts: workouts, checkIns: checkIns, now: now)
    }

    /// The finished weeks one report covers, newest first, and the week
    /// before it, so a check-in can compare. Reads only those weeks'
    /// workouts, so opening a report costs the same with years of history.
    /// - Parameters:
    ///   - from: the period's first local date, "2026-12-07".
    ///   - to: the period's last local date.
    @MainActor
    public static func weeks(in context: ModelContext, from: String, to: String, now: Date = .now) -> [WeekReport] {
        let calendar = Calendar.iso
        guard let first = ProgramBook.date(from: from, calendar: calendar),
            let last = ProgramBook.date(from: to, calendar: calendar),
            let monday = calendar.dateInterval(of: .weekOfYear, for: first)?.start,
            let start = calendar.date(byAdding: .day, value: -7, to: monday),
            let end = calendar.date(byAdding: .day, value: 1, to: last)
        else { return [] }
        let interval = DateInterval(start: start, end: end)
        // Every set of those weeks in one read instead of one per exercise.
        // Held until the figures are built, so the context keeps them loaded.
        let exercises = (try? context.fetch(WorkoutQuery.exercises(in: interval))) ?? []
        var descriptor = WorkoutQuery.completed(in: interval)
        descriptor.relationshipKeyPathsForPrefetching = [\.exercises]
        let workouts = withExtendedLifetime(exercises) {
            ((try? context.fetch(descriptor)) ?? []).map {
                (startedAt: $0.startedAt, figures: WorkoutQuery.figures(of: $0))
            }
        }
        return WeekReport.weeks(workouts: workouts, checkIns: [], now: now).filter { $0.id <= to }
    }
}
