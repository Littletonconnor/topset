import Contracts
import DesignSystem
import Store
import SwiftUI

/// Pinned on the Your progress page, as in Apple's Health: the charts and
/// findings the lifter chose, one under another at full width, in their order.
/// Edit opens Edit Pinned, where they are ordered; a long press removes one.
struct PinnedSection: View {
    let items: [HomeItemRecord]
    let data: HomeData
    let content: PinnedContent
    let actions: PinnedActions

    var body: some View {
        TitledSection("Pinned", action: ("Edit", { actions.edit() })) {
            VStack(spacing: Space.s3) {
                ForEach(items) { item in
                    switch item {
                    case .widget(let id, let type): chart(id, type)
                    // A finding the lifter cleared leaves its place.
                    case .insight(_, let id): if let insight = content.pinned[id.rawValue] { finding(insight) }
                    }
                }
            }
        }
    }

    private func chart(_ id: String, _ type: WidgetType) -> some View {
        WidgetView(type: type, data: data, onRoute: actions.route)
            .contentShape(.contextMenuPreview, .rect(cornerRadius: Radius.xl))
            .contextMenu {
                Button("Edit Pinned", systemImage: "pin") { actions.edit() }
                Button("Remove", systemImage: "pin.slash", role: .destructive) { actions.remove(id) }
            }
            .modifier(SwipeToRemove { actions.remove(id) })
    }

    @ViewBuilder
    private func finding(_ insight: HomeInsight) -> some View {
        if let record = insight.record {
            InsightCard(
                insight: insight, record: record,
                onOpen: { content.handlers.open(insight) }, onAction: { content.handlers.act(insight, $0) },
                onAnswer: { content.handlers.answer(insight, $0) }
            )
            .contentShape(.contextMenuPreview, .rect(cornerRadius: Radius.xl))
            .contextMenu { InsightMenu(insight: insight, handlers: content.handlers) }
        }
    }
}

/// What Pinned draws besides charts: the lifter's pinned findings.
struct PinnedContent {
    let pinned: [String: HomeInsight]
    let handlers: InsightHandlers
}

/// What Pinned asks Home to do.
struct PinnedActions {
    let route: (HomeRoute) -> Void
    let remove: (String) -> Void
    let edit: () -> Void
}

/// A pinned chart swipes left to Remove on iOS 27, as in Mail; on iOS 26 the
/// long press does. A finding keeps its own swipe.
private struct SwipeToRemove: ViewModifier {
    let remove: () -> Void

    func body(content: Content) -> some View {
        if #available(iOS 27, *) {
            content.swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button("Remove", systemImage: "pin.slash", role: .destructive) { remove() }
            }
        } else {
            content
        }
    }
}
