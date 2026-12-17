import Contracts
import Foundation

nonisolated extension HomeData {
    /// The lifts an Est. max card shows: the ones the lifter chose that have
    /// an est. max, or with none chosen, their three most-trained.
    func strengthLifts(_ widget: BuiltInWidget) -> [Lift] {
        let chosen = widget.exerciseIDs.compactMap { lifts[$0] }
        let shown = chosen.isEmpty ? liftRanking.compactMap { lifts[$0] } : chosen
        return Array(shown.prefix(BuiltInWidget.maxLifts))
    }

    /// Every lift a pinned Est. max card shows, so Highlights never repeats one.
    func pinnedLifts(_ items: [HomeItemRecord]) -> Set<String> {
        let widgets = items.flatMap { item -> [BuiltInWidget] in
            switch item {
            case .widget(_, _, let widget): [widget]
            case .stack(_, _, let widgets): widgets
            case .insight, .aiStack: []
            }
        }
        return Set(widgets.filter { $0.type == .strength }.flatMap { strengthLifts($0).map(\.exerciseID) })
    }
}
