import Contracts
import DesignSystem
import Store
import SwiftUI

/// The lifter's widgets, stacks, pinned insights and the AI stack on a
/// two-column grid. Long-press opens a widget's menu (sizes, move, Edit
/// Home, Remove); in edit mode items jiggle and show a remove badge.
struct HomeGrid: View {
    let items: [HomeItemRecord]
    /// Outlines of widgets still to come, after the lifter's own.
    var upcoming: [WidgetType] = []
    let data: HomeData
    let content: HomeGridContent
    let editing: Bool
    let actions: HomeGridActions

    var body: some View {
        VStack(spacing: Space.s3) {
            ForEach(rows) { row in
                HStack(spacing: Space.s3) {
                    ForEach(row.items) { item in
                        if let type = outlined[item.id] {
                            UpcomingTile(type: type, facts: data.facts)
                        } else {
                            cell(item)
                        }
                    }
                    if row.items.count == 1, row.items.first?.size == .small {
                        Color.clear.frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    private var rows: [HomeGridRows.Row] { HomeGridRows.rows(shown + outlines) }

    /// A connected AI with nothing to say takes no space; edit mode still shows its place.
    private var shown: [HomeItemRecord] {
        guard !editing, content.hasAI, content.stacked.isEmpty else { return items }
        return items.filter { if case .aiStack = $0 { false } else { true } }
    }

    private var outlines: [HomeItemRecord] {
        guard !editing else { return [] }
        return upcoming.map { type in
            HomeItemRecord.widget(id: "upcoming-\(type.rawValue)", size: .small, widget: BuiltInWidget(type: type))
        }
    }

    private var outlined: [String: WidgetType] {
        Dictionary(
            uniqueKeysWithValues: outlines.compactMap { item in
                HomeStarter.widgetTypes(item).first.map { (item.id, $0) }
            })
    }

    private func cell(_ item: HomeItemRecord) -> some View {
        HomeItemView(item: item, data: data, content: content, actions: actions)
            .frame(maxWidth: .infinity)
            .allowsHitTesting(!editing)
            .contentShape(.rect(cornerRadius: Radius.xl))
            .contextMenu { if editing || !item.isInsightLike { WidgetMenu(item: item, actions: actions) } }
            .overlay(alignment: .topLeading) { if editing { removeBadge(item) } }
            .modifier(Jiggle(active: editing))
    }

    private func removeBadge(_ item: HomeItemRecord) -> some View {
        Button("Remove", systemImage: "minus") { actions.remove(item.id) }
            .labelStyle(.iconOnly)
            .font(.footnote.weight(.bold))
            .foregroundStyle(Palette.ink)
            .frame(width: 26, height: 26)
            .background(Palette.surface3, in: .circle)
            .offset(x: -8, y: -8)
            .frame(minWidth: HitTarget.min, minHeight: HitTarget.min, alignment: .topLeading)
    }
}

/// What the grid draws besides widgets: the AI stack's insights and pinned ones.
struct HomeGridContent {
    let stacked: [HomeInsight]
    let pinned: [String: HomeInsight]
    let hasAI: Bool
    let handlers: InsightHandlers
}

/// What the grid asks Home to do.
struct HomeGridActions {
    let route: (HomeRoute) -> Void
    let setGoal: () -> Void
    let resize: (String, WidgetSize) -> Void
    let remove: (String) -> Void
    /// Moves an item one place earlier (-1) or later (1).
    let shift: (String, Int) -> Void
    let edit: () -> Void
}

/// One item: a widget, a stack paging sideways, a pinned insight or the AI stack.
struct HomeItemView: View {
    let item: HomeItemRecord
    let data: HomeData
    let content: HomeGridContent
    let actions: HomeGridActions
    /// A stack's pages grow with the text, as each tile does.
    @ScaledMetric(relativeTo: .body) private var textScale: CGFloat = 1

    var body: some View {
        switch item {
        case .widget(_, let size, let widget):
            WidgetView(widget: widget, size: size, data: data, onRoute: actions.route, onSetGoal: actions.setGoal)
        case .stack(_, let size, let widgets):
            TabView {
                ForEach(Array(widgets.enumerated()), id: \.offset) { _, widget in
                    WidgetView(
                        widget: widget, size: size, data: data, onRoute: actions.route, onSetGoal: actions.setGoal)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: WidgetSizeClass(size).height(scaled: textScale))
        case .insight(_, let size, let insightID):
            if let insight = content.pinned[insightID.rawValue], let record = insight.record {
                InsightCard(
                    insight: insight, record: record, size: WidgetSizeClass(size),
                    onOpen: { content.handlers.open(insight) }, onAction: { content.handlers.act(insight, $0) },
                    onAnswer: { content.handlers.answer(insight, $0) }
                )
                .contextMenu { InsightMenu(insight: insight, handlers: content.handlers) }
            }
        case .aiStack(_, let size):
            AIStack(
                insights: content.stacked, size: WidgetSizeClass(size), hasAI: content.hasAI, handlers: content.handlers
            )
        }
    }
}

/// A widget's long-press menu, as on the iPhone Home Screen.
struct WidgetMenu: View {
    let item: HomeItemRecord
    let actions: HomeGridActions

    var body: some View {
        ForEach(sizes, id: \.self) { size in
            Button {
                actions.resize(item.id, size)
            } label: {
                Label(size.title, systemImage: item.size == size ? "checkmark" : size.systemImage)
            }
        }
        Divider()
        Button("Move up", systemImage: "arrow.up") { actions.shift(item.id, -1) }
        Button("Move down", systemImage: "arrow.down") { actions.shift(item.id, 1) }
        Button("Edit Home", systemImage: "square.grid.2x2") { actions.edit() }
        Button("Remove", systemImage: "minus.circle", role: .destructive) { actions.remove(item.id) }
    }

    private var sizes: [WidgetSize] {
        if case .aiStack = item { return [.medium, .large] }
        return WidgetSize.allCases
    }
}

extension WidgetSize {
    var title: String {
        switch self {
        case .small: String(localized: "Small")
        case .medium: String(localized: "Medium")
        case .large: String(localized: "Large")
        }
    }

    var systemImage: String {
        switch self {
        case .small: "square"
        case .medium: "rectangle"
        case .large: "square.split.1x2"
        }
    }
}

extension HomeItemRecord {
    /// Pinned insights bring their own menu.
    var isInsightLike: Bool {
        if case .insight = self { return true }
        return false
    }
}

/// The edit-mode wiggle, off when Reduce Motion is on. The angle comes from
/// the clock only while editing, so nothing moves on load and Done stops
/// every widget at once; the view's identity never changes, so widgets keep
/// their state.
struct Jiggle: ViewModifier {
    let active: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// One full wiggle, left and back, in seconds.
    private static let period = 0.28

    func body(content: Content) -> some View {
        let moving = active && !reduceMotion
        TimelineView(.animation(minimumInterval: nil, paused: !moving)) { context in
            let phase = context.date.timeIntervalSinceReferenceDate / Self.period * 2 * .pi
            content.rotationEffect(.degrees(moving ? sin(phase) * 1.2 : 0))
        }
    }
}
