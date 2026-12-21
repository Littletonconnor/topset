import Contracts
import DesignSystem
import Store
import SwiftUI

/// Pinned on Home, as in Apple's Health: the charts and findings the lifter
/// chose, one under another at full width, in their order. Edit opens Edit
/// Pinned; a long press moves or removes one. Under them, a row to every
/// lift and chart in History.
struct PinnedSection: View {
    let items: [HomeItemRecord]
    let data: HomeData
    let content: PinnedContent
    let actions: PinnedActions

    var body: some View {
        HomeSection("Pinned", action: ("Edit", { actions.edit() })) {
            VStack(spacing: Space.s3) {
                ForEach(shown) { item in
                    PinnedItemView(item: item, data: data, content: content, actions: actions)
                        .contentShape(.contextMenuPreview, .rect(cornerRadius: Radius.xl))
                        .contextMenu {
                            if !item.isInsight { PinnedMenu(item: item, items: shown, actions: actions) }
                        }
                        .modifier(SwipeToRemove(item: item, actions: actions))
                }
                everyChart
            }
        }
    }

    private var shown: [HomeItemRecord] { Self.shown(items, pinned: content.pinned) }

    /// Pinned items with something to draw: a finding the lifter cleared leaves its place.
    static func shown(_ items: [HomeItemRecord], pinned: [String: HomeInsight]) -> [HomeItemRecord] {
        items.filter { item in
            guard item.isPinned else { return false }
            if case .insight(_, _, let id) = item { return pinned[id.rawValue] != nil }
            return true
        }
    }

    private var everyChart: some View {
        Button {
            actions.route(.history)
        } label: {
            HStack(spacing: Space.s3) {
                RowIcon("chart.bar.xaxis")
                Text("Every lift and chart").font(.topsetBody).foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .frame(minHeight: HitTarget.min + Space.s3)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
    }
}

/// What Pinned draws besides widgets: the lifter's pinned findings.
struct PinnedContent {
    let pinned: [String: HomeInsight]
    let handlers: InsightHandlers
}

/// What Pinned asks Home to do.
struct PinnedActions {
    let route: (HomeRoute) -> Void
    let setGoal: () -> Void
    let remove: (String) -> Void
    /// Moves an item one place earlier (-1) or later (1) among the pinned.
    let shift: (String, Int) -> Void
    let edit: () -> Void
}

/// One pinned item at full width: a widget, a stack paging sideways, or a finding.
struct PinnedItemView: View {
    let item: HomeItemRecord
    let data: HomeData
    let content: PinnedContent
    let actions: PinnedActions
    /// A stack's pages grow with the text, as each card does.
    @ScaledMetric(relativeTo: .body) private var textScale: CGFloat = 1

    var body: some View {
        switch item {
        case .widget(_, let size, let widget):
            WidgetView(
                widget: widget, size: Self.width(size), data: data, onRoute: actions.route, onSetGoal: actions.setGoal)
        case .stack(_, let size, let widgets):
            TabView {
                ForEach(Array(widgets.enumerated()), id: \.offset) { _, widget in
                    WidgetView(
                        widget: widget, size: Self.width(size), data: data, onRoute: actions.route,
                        onSetGoal: actions.setGoal)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: WidgetSizeClass(Self.width(size)).height(scaled: textScale))
        case .insight(_, _, let insightID):
            if let insight = content.pinned[insightID.rawValue], let record = insight.record {
                InsightCard(
                    insight: insight, record: record, size: .medium,
                    onOpen: { content.handlers.open(insight) }, onAction: { content.handlers.act(insight, $0) },
                    onAnswer: { content.handlers.answer(insight, $0) }
                )
                .contextMenu { InsightMenu(insight: insight, handlers: content.handlers) }
            }
        case .aiStack:
            EmptyView()
        }
    }

    /// Every pinned chart spans the screen: a small one draws as medium, a large one stays large.
    static func width(_ size: WidgetSize) -> WidgetSize { size == .small ? .medium : size }
}

/// A pinned chart's long-press menu.
struct PinnedMenu: View {
    let item: HomeItemRecord
    let items: [HomeItemRecord]
    let actions: PinnedActions

    var body: some View {
        if items.first?.id != item.id {
            Button("Move up", systemImage: "arrow.up") { actions.shift(item.id, -1) }
        }
        if items.last?.id != item.id {
            Button("Move down", systemImage: "arrow.down") { actions.shift(item.id, 1) }
        }
        Button("Edit Pinned", systemImage: "pin") { actions.edit() }
        Button("Remove", systemImage: "pin.slash", role: .destructive) { actions.remove(item.id) }
    }
}

extension HomeItemRecord {
    /// Pinned findings bring their own menu.
    var isInsight: Bool {
        if case .insight = self { return true }
        return false
    }

    /// Swaps the item with the one `step` places away among those Pinned shows,
    /// leaving every other item where it is.
    static func shift(_ id: String, by step: Int, in items: [HomeItemRecord], shown: [HomeItemRecord])
        -> [HomeItemRecord]
    {
        guard let at = shown.firstIndex(where: { $0.id == id }), shown.indices.contains(at + step),
            let from = items.firstIndex(where: { $0.id == id }),
            let to = items.firstIndex(where: { $0.id == shown[at + step].id })
        else { return items }
        var next = items
        next.swapAt(from, to)
        return next
    }
}

/// A pinned chart swipes left to Remove on iOS 27, as in Mail; a finding
/// keeps its own swipe, and on iOS 26 the long press removes either.
private struct SwipeToRemove: ViewModifier {
    let item: HomeItemRecord
    let actions: PinnedActions

    func body(content: Content) -> some View {
        if #available(iOS 27, *), !item.isInsight {
            content.swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button("Remove", systemImage: "pin.slash", role: .destructive) { actions.remove(item.id) }
            }
        } else {
            content
        }
    }
}
