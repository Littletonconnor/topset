import APIClient
import Contracts
import Foundation
import SwiftData

/// Home: the phone sends the lifter's layout, goals and taps on insights, and
/// reads back the insights every AI posted and the blocks dismissals made.
extension SyncEngine {
    func sendHome(_ entry: OutboxEntry, using api: TopsetAPI) async throws {
        switch entry.kind {
        case .putHomeLayout:
            guard let layout = fetchOne(HomeLayoutState.self, id: entry.recordID) else { return }
            try await api.putHomeLayout(layout.record)
        case .putGoal:
            guard let goal = fetchOne(LifterGoal.self, id: entry.recordID), let record = goal.record else { return }
            try await api.putGoal(record)
        case .postInsightEvent:
            guard let event = fetchOne(HomeInsightEvent.self, id: entry.recordID), let record = event.record,
                let insightID = InsightID(rawValue: event.insightID)
            else { return }
            try await api.postInsightEvent(insightID, record)
            modelContext.delete(event)
        case .deleteSuppression:
            guard let id = SuppressionID(rawValue: entry.recordID) else { return }
            try await api.deleteSuppression(id)
        default:
            return
        }
    }

    /// Copies the server's insights and blocks to the phone, and on a phone
    /// with no layout yet (a new install) takes the one another phone sent.
    func pullHome(using api: TopsetAPI, now: Date) async throws {
        let list = try await api.insights()
        let unsent = Set(
            (Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<HomeInsightEvent>()) } ?? []).map(\.insightID)
        )
        let local = Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<HomeInsight>()) } ?? []
        let byID = Dictionary(local.map { ($0.id, $0) }) { first, _ in first }
        for record in list.insights {
            if let existing = byID[record.id.rawValue] {
                existing.update(from: record, keepingLocal: unsent.contains(record.id.rawValue))
            } else {
                modelContext.insert(HomeInsight(record))
            }
        }
        // Ended on the server (resolved, expired, replaced): gone from Home too.
        let live = Set(list.insights.map(\.id.rawValue))
        for insight in local where !live.contains(insight.id) && !unsent.contains(insight.id) {
            modelContext.delete(insight)
        }
        Diagnostics.attempt { try modelContext.delete(model: InsightBlock.self) }
        for record in list.suppressions { modelContext.insert(InsightBlock(record)) }
        try await pullLayoutAndGoals(using: api, now: now)
        save()
    }

    private func pullLayoutAndGoals(using api: TopsetAPI, now: Date) async throws {
        if fetchOne(HomeLayoutState.self, id: HomeLayoutState.rowID) == nil, let record = try await api.homeLayout() {
            modelContext.insert(HomeLayoutState(record: record, at: now))
        }
        let known = Set((Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<LifterGoal>()) } ?? []).map(\.id))
        for record in try await api.goals() where !known.contains(record.id.rawValue) {
            modelContext.insert(LifterGoal(record, at: now))
        }
    }
}

extension HomeLayoutState: Identified {}
extension LifterGoal: Identified {}
extension HomeInsightEvent: Identified {}
