import Contracts
import Foundation
import OSLog
import Store
import SwiftData
import Training

/// Reads what Today draws on a context of its own, off the main actor, so
/// opening it and every tap stay within their budgets.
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
        let programs = read { try context.fetch(ProgramQuery.all()) } ?? []
        let inputs = Inputs(
            workouts: workouts,
            totalWorkouts: read { try context.fetchCount(WorkoutQuery.completed()) } ?? workouts.count,
            loggedHere: read { try context.fetchCount(WorkoutQuery.loggedHere()) } ?? workouts.count,
            program: programs.first { $0.status == .active })
        return HomeData(inputs, now: now)
    }

    /// One read, or nil after reporting why it failed: Today then shows what
    /// it could read rather than nothing at all.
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

    /// The health day changed last, deleted ones included. Every save stamps its
    /// rows, so this one row moves whenever a weigh-in or a night does, and
    /// Today knows to read how the week went again.
    static func latestHealth() -> FetchDescriptor<BodyMetric> {
        var descriptor = FetchDescriptor<BodyMetric>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return descriptor
    }
}
