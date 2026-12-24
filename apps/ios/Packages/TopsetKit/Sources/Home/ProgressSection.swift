import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// Your progress on Today: three rows at most, this week's news first and then
/// the numbers the lifter pinned. See all opens every one of them, with the
/// full charts. Takes no space with nothing to say.
struct ProgressSection: View {
    let items: [ProgressItem]
    let actions: ProgressActions
    let now: Date
    let seeAll: () -> Void

    var body: some View {
        if !items.isEmpty {
            TitledSection("Your progress", action: ("See all", seeAll)) {
                ProgressCard(items: items, actions: actions, now: now, seeAll: seeAll)
            }
        }
    }
}

/// What the rows of Your progress ask Home to do.
struct ProgressActions {
    let handlers: InsightHandlers
    let route: (HomeRoute) -> Void
    /// Resizes your month's challenge, from its row's long-press menu.
    let resize: (MonthChallenge.Size) -> Void
}

/// Rows of Your progress in one card.
struct ProgressCard: View {
    let items: [ProgressItem]
    let actions: ProgressActions
    let now: Date
    /// Opens the full chart of a pinned number with no screen of its own.
    var seeAll: () -> Void = {}

    private var handlers: InsightHandlers { actions.handlers }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(items) { item in
                if item.id != items.first?.id {
                    Divider().overlay(Palette.separator).padding(
                        .leading, Space.s4 + ProgressRow.markWidth + Space.s3)
                }
                row(item)
            }
        }
        .cardSurface()
    }

    @ViewBuilder
    private func row(_ item: ProgressItem) -> some View {
        switch item {
        case .finding(let insight, let record): findingRow(insight, record)
        case .news(let news):
            Button {
                actions.route(news.route)
            } label: {
                ProgressRow(
                    mark: news.mark, title: Text(verbatim: news.sentence), detail: news.detail, picture: news.picture)
            }
            .buttonStyle(.plain)
            .zoomSource(news.route.zoomID)
            .contextMenu {
                if news.id == HomeHighlight.monthChallengeID { sizeMenu }
            }
        case .number(let number):
            Button {
                if let route = number.route { actions.route(route) } else { seeAll() }
            } label: {
                ProgressRow(
                    mark: number.mark, title: Text(verbatim: number.title), detail: number.detail,
                    picture: number.picture)
            }
            .buttonStyle(.plain)
            .zoomSource(number.route?.zoomID)
        }
    }

    /// A finding opens its own screen; long-press, or a swipe left on iOS 27,
    /// holds Pin, Show less and Clear.
    private func findingRow(_ finding: HomeInsight, _ record: InsightRecord) -> some View {
        Button {
            handlers.open(finding)
        } label: {
            FindingRow(record: record, now: now)
        }
        .buttonStyle(.plain)
        .contextMenu { InsightMenu(insight: finding, handlers: handlers) }
        .findingSwipe(finding, handlers: handlers)
        .accessibilityAction(named: Text("Clear")) { handlers.dismiss(finding) }
        .onAppear { handlers.seen(finding) }
        .motionTransition(.fade)
    }

    @ViewBuilder
    private var sizeMenu: some View {
        Button("Easy: your usual month") { actions.resize(.easy) }
        Button("Challenging: one day more") { actions.resize(.challenging) }
        Button("Stretch: three days more") { actions.resize(.stretch) }
    }
}

extension View {
    /// Clear and Pin behind a swipe left, where the system offers swipes on
    /// cards (iOS 27); on iOS 26 the long-press menu holds them.
    @ViewBuilder
    fileprivate func findingSwipe(_ finding: HomeInsight, handlers: InsightHandlers) -> some View {
        if #available(iOS 27, *) {
            swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button("Clear", systemImage: "xmark", role: .destructive) { handlers.dismiss(finding) }
                Button(finding.pinned ? "Unpin" : "Pin", systemImage: finding.pinned ? "pin.slash" : "pin") {
                    handlers.pin(finding, !finding.pinned)
                }
            }
        } else {
            self
        }
    }
}
