import SwiftUI

/// A row of on/off buttons sharing the width: training days ("M T W") in
/// onboarding, Settings and the program builder, and plate sizes in a gym.
/// Selected ones are volt.
public struct ToggleStrip<Item: Hashable>: View {
    private let items: [Item]
    private let selected: [Item]
    private let minimum: Int
    private let letter: (Item) -> String
    private let name: (Item) -> String
    private let onChange: ([Item]) -> Void

    /// - Parameters:
    ///   - items: every option, in the order shown.
    ///   - minimum: how many must stay on; a tap that would go below is ignored.
    ///   - letter: what the button shows: "M", "45".
    ///   - name: what VoiceOver reads: "Monday", "45 pound plates".
    public init(
        items: [Item],
        selected: [Item],
        minimum: Int = 0,
        letter: @escaping (Item) -> String,
        name: @escaping (Item) -> String,
        onChange: @escaping ([Item]) -> Void
    ) {
        self.items = items
        self.selected = selected
        self.minimum = minimum
        self.letter = letter
        self.name = name
        self.onChange = onChange
    }

    public var body: some View {
        HStack(spacing: Space.s1) {
            ForEach(items, id: \.self) { item in
                let on = selected.contains(item)
                Button {
                    let next =
                        on ? selected.filter { $0 != item } : items.filter { selected.contains($0) || $0 == item }
                    if next.count >= minimum { onChange(next) }
                } label: {
                    Text(verbatim: letter(item))
                        .font(.topsetHeadline)
                        .foregroundStyle(on ? Palette.onAccent : Palette.ink)
                        .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                        .background(on ? Palette.accent : Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: name(item)))
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: selected)
    }
}
