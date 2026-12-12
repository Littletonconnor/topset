import SwiftUI

/// Rows inside a form section that turn on and off with a check, the way
/// iOS Settings picks several things from a list: the plates a gym has.
public struct CheckRows<Item: Hashable>: View {
    private let items: [Item]
    @Binding private var selected: [Item]
    private let title: (Item) -> String

    /// - Parameters:
    ///   - items: every option, in the order shown; `selected` keeps that order.
    ///   - title: what the row says: "45 lb".
    public init(_ items: [Item], selected: Binding<[Item]>, title: @escaping (Item) -> String) {
        self.items = items
        _selected = selected
        self.title = title
    }

    public var body: some View {
        ForEach(items, id: \.self) { item in
            let on = selected.contains(item)
            Button {
                selected = items.filter { $0 == item ? !on : selected.contains($0) }
            } label: {
                HStack {
                    Text(verbatim: title(item)).foregroundStyle(Palette.ink)
                    Spacer()
                    if on {
                        Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(Palette.accentText)
                    }
                }
                .contentShape(.rect)
            }
            .accessibilityAddTraits(on ? .isSelected : [])
        }
        .sensoryFeedback(.selection, trigger: selected)
    }
}
