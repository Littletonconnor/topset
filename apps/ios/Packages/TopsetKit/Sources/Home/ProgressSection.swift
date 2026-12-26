import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// Your progress on Today: three cards at most, each its own picture, this
/// week's news first and then the charts the lifter pinned. See all opens
/// every one of them. Takes no space with nothing to say.
struct ProgressSection: View {
    let items: [ProgressItem]
    let data: HomeData
    let actions: ProgressActions
    let seeAll: () -> Void

    var body: some View {
        if !items.isEmpty {
            TitledSection("Your progress", action: ("See all", seeAll)) {
                ProgressCards(items: items, data: data, actions: actions)
            }
        }
    }
}

/// What the cards of Your progress ask Home to do.
struct ProgressActions {
    let handlers: InsightHandlers
    let route: (HomeRoute) -> Void
    let setGoal: () -> Void
    /// Resizes your month's challenge, from its card's long-press menu.
    let resize: (MonthChallenge.Size) -> Void
}

/// The cards of Your progress, one under another.
struct ProgressCards: View {
    let items: [ProgressItem]
    let data: HomeData
    let actions: ProgressActions

    private var handlers: InsightHandlers { actions.handlers }

    var body: some View {
        VStack(spacing: Space.s3) {
            ForEach(items) { item in
                card(item).contentShape(.contextMenuPreview, .rect(cornerRadius: Radius.xl))
            }
        }
    }

    @ViewBuilder
    private func card(_ item: ProgressItem) -> some View {
        switch item {
        case .finding(let insight, let record): finding(insight, record)
        case .news(let news):
            if news.id == HomeHighlight.monthChallengeID {
                highlight(news).contextMenu { sizeMenu }
            } else {
                highlight(news)
            }
        case .chart(let widget):
            WidgetView(widget: widget, size: .medium, data: data, onRoute: actions.route, onSetGoal: actions.setGoal)
        }
    }

    private func highlight(_ news: HomeHighlight) -> some View {
        Button {
            actions.route(news.route)
        } label: {
            HighlightCard(news: news).accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
        .zoomSource(news.route.zoomID)
    }

    /// A finding opens its own screen; long-press, or a swipe left on iOS 27,
    /// holds Pin, Show less and Clear.
    private func finding(_ finding: HomeInsight, _ record: InsightRecord) -> some View {
        Button {
            handlers.open(finding)
        } label: {
            FindingCard(record: record, now: data.now)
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
