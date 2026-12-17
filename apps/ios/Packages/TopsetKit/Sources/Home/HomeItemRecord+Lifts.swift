import Contracts

extension HomeItemRecord {
    /// The Est. max card's widget, when this item is one.
    var strengthWidget: BuiltInWidget? {
        if case .widget(_, _, let widget) = self, widget.type == .strength { return widget }
        return nil
    }

    /// The Est. max card showing these lifts, in this order; any other item unchanged.
    func choosingLifts(_ ids: [String]) -> HomeItemRecord {
        guard case .widget(let id, let size, var widget) = self, widget.type == .strength else { return self }
        widget.exerciseIDs = Array(ids.prefix(BuiltInWidget.maxLifts))
        return .widget(id: id, size: size, widget: widget)
    }
}
