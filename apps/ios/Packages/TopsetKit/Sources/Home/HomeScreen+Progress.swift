import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Your progress on Today, and the page behind its See all: the cards each
/// shows, worked out when the log, the pinned charts or the findings change.
extension HomeScreen {
    /// A look back waiting to be opened, then what Topset noticed about other lifts.
    func found() -> [HomeHighlight] {
        let firstMonth = HomeHighlight.firstMonth(data.firstMonth, opened: recapsOpened)
        let recap = firstMonth ?? HomeHighlight.recap(data.recaps, in: data, opened: recapsOpened)
        let said = firstMonth == nil ? nil : data.firstMonth?.best?.id
        return [recap].compactMap(\.self)
            + HomeHighlight.from(data, skipping: Set([said].compactMap(\.self)))
    }

    /// Findings show while the AI that writes them is connected.
    private var findings: [HomeInsight] { connections.isEmpty ? [] : stacked }

    /// Works out the cards of Your progress, once each time the log, the pinned
    /// charts or the findings change.
    func arrangeProgress() {
        progressCards = ProgressItem.today(
            findings: findings, news: highlights, pinned: ProgressItem.pinned(items, insights: pinned))
        // A record a pinned Records chart shows isn't news on the same page.
        let recordsPinned = HomeStarter.types(items).contains(.records)
        changes = ProgressItem.changes(
            findings: findings, news: highlights.filter { !(recordsPinned && $0.isRecord) })
    }

    /// Your progress on Today: three cards at most.
    var progress: some View {
        ProgressSection(items: progressCards, data: data, actions: progressActions) { showsProgress = true }
    }

    /// Everything behind See all.
    var progressScreen: ProgressScreen {
        ProgressScreen(
            changes: changes, actions: progressActions,
            pinned: PinnedSection(
                items: items, data: data, content: PinnedContent(pinned: pinned, handlers: handlers), actions: actions)
        )
    }

    private var progressActions: ProgressActions {
        ProgressActions(handlers: handlers, route: onRoute)
    }
}
