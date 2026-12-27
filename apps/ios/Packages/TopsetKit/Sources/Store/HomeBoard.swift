import Contracts
import Foundation
import SwiftData
import os

/// Every write Home makes: the lifter's layout and goals, and their
/// taps on an AI's insights. Each lands on the phone first and is queued in
/// the outbox in the same save, so Home changes at once, online or not.
@MainActor
public struct HomeBoard {
    private static let log = Logger(subsystem: "app.topset.Topset", category: "home")
    let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    /// The layout on this phone, or nil before Home has saved one.
    public func layout() -> HomeLayoutState? {
        let id = HomeLayoutState.rowID
        var descriptor = FetchDescriptor<HomeLayoutState>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    /// Saves the layout whole. `byLifter` marks Home as edited, which stops
    /// Topset adding charts on its own from then on.
    public func save(items: [HomeItemRecord], byLifter: Bool, at date: Date = .now) {
        let current = layout()
        let record = HomeLayoutRecord(
            items: Array(items.prefix(HomeLayoutRecord.maxItems)),
            editedAt: byLifter ? date : current?.editedAt,
            cadences: HomeLayoutRecord.Cadence.defaults)
        write(record, to: current, at: date)
    }

    private func write(_ record: HomeLayoutRecord, to current: HomeLayoutState?, at date: Date) {
        if let current {
            current.apply(record, at: date)
        } else {
            context.insert(HomeLayoutState(record: record, at: date))
        }
        Outbox.enqueue(.putHomeLayout, recordID: HomeLayoutState.rowID, in: context, at: date)
        commit("home.layout")
    }

    /// Keeps the target a Milestone finding offers with Track this goal.
    @discardableResult
    public func addGoal(_ target: LifterGoalRecord.Target, by: String? = nil, at date: Date = .now) -> LifterGoal {
        let goal = LifterGoal(target: target, by: by, at: date)
        context.insert(goal)
        Outbox.enqueue(.putGoal, recordID: goal.id, in: context, at: date)
        commit("home.goal")
        return goal
    }

    public func remove(_ goal: LifterGoal, at date: Date = .now) {
        goal.status = .removed
        Outbox.enqueue(.putGoal, recordID: goal.id, in: context, at: date)
        commit("home.goal")
    }

    /// Lifts a dismissal's block early, from Your AI on Home.
    public func lift(_ block: InsightBlock, at date: Date = .now) {
        Outbox.enqueue(.deleteSuppression, recordID: block.id, in: context, at: date)
        context.delete(block)
        commit("home.block")
    }

    func commit(_ area: String) {
        do {
            try context.save()
        } catch {
            Self.log.error("Could not save Home: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: area)
        }
    }
}
