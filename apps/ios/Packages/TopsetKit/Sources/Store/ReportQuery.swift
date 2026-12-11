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
}
