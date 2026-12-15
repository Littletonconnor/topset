import SwiftUI

/// A row of chips that scrolls sideways, one of them chosen, filled with ink:
/// the filter above a long list, the way Fitness and Music narrow theirs.
/// Add exercise uses it for muscles, in a program and mid-workout.
public struct FilterChips<Item: Hashable & Identifiable>: View {
    private let items: [Item]
    private let title: (Item) -> String
    @Binding private var selection: Item

    public init(_ items: [Item], selection: Binding<Item>, title: @escaping (Item) -> String) {
        self.items = items
        self.title = title
        _selection = selection
    }

    public var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Space.s2) {
                ForEach(items) { item in
                    let on = item == selection
                    Button {
                        Motion.animate(.layout) { selection = item }
                    } label: {
                        Text(verbatim: title(item))
                            .font(.topsetFootnote.weight(.semibold))
                            .foregroundStyle(on ? Palette.bg : Palette.ink)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 34)
                            .background(on ? Palette.ink : Palette.fillControl, in: .capsule)
                            .frame(minHeight: HitTarget.min)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .padding(.horizontal, Space.s4)
        }
        .scrollIndicators(.hidden)
        .cue(.selection, trigger: selection)
    }
}
