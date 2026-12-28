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
        async let goals = api.goals()
        let insights = try await api.insights()
        take(insights)
        try await pullLayout(using: api, now: now)
        take(try await goals, now: now)
        save()
    }

    func take(_ list: InsightList) {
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
        takeBlocks(list.suppressions)
    }

    /// Brings the phone's blocks in line with the server's: new ones arrive, lifted ones go.
    private func takeBlocks(_ records: [SuppressionRecord]) {
        let local = Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<InsightBlock>()) } ?? []
        let byID = Dictionary(local.map { ($0.id, $0) }) { first, _ in first }
        for record in records {
            if let existing = byID[record.id.rawValue] {
                existing.update(from: record)
            } else {
                modelContext.insert(InsightBlock(record))
            }
        }
        let live = Set(records.map(\.id.rawValue))
        for block in local where !live.contains(block.id) { modelContext.delete(block) }
    }

    func pullLayout(using api: TopsetAPI, now: Date) async throws {
        if fetchOne(HomeLayoutState.self, id: HomeLayoutState.rowID) == nil, let record = try await api.homeLayout() {
            modelContext.insert(HomeLayoutState(record: record, at: now))
        }
    }

    func take(_ records: [LifterGoalRecord], now: Date) {
        let known = Set((Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<LifterGoal>()) } ?? []).map(\.id))
        for record in records where !known.contains(record.id.rawValue) {
            modelContext.insert(LifterGoal(record, at: now))
        }
    }
}

extension HomeLayoutState: Identified {}
extension LifterGoal: Identified {}
extension HomeInsightEvent: Identified {}
