import DesignSystem
import SwiftUI

/// Someone with a bar: their face, how much of their own plan they have done,
/// and the bar. In the largest text the bar makes way for the words, which hold its count.
struct PersonBarRow<Trailing: View>: View {
    let bar: PersonBar
    /// What they did last and when, under the count.
    let last: [String]
    /// A chevron where nothing else follows the bar.
    let isLink: Bool
    let onOpen: () -> Void
    @ViewBuilder let trailing: Trailing

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout =
            typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s1))
            : AnyLayout(HStackLayout(spacing: Space.s1))
        layout {
            Button(action: onOpen) { label }.buttonStyle(.plain)
            trailing
        }
        .padding(.leading, Space.s4)
        .padding(.trailing, Space.s3)
        .padding(.vertical, Space.s2)
    }

    private var label: some View {
        HStack(spacing: Space.s2) {
            FriendFace(id: bar.id, name: bar.displayName, me: bar.me, color: bar.color)
                .padding(.trailing, Space.s1)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: bar.name).font(.topsetHeadline).maxLines(1)
                Text(verbatim: bar.count).font(.topsetBody).monospacedDigit()
                // On one line, or a line each beside a bar that leaves too little room.
                if !last.isEmpty {
                    ViewThatFits(in: .horizontal) {
                        Text(verbatim: last.joined(separator: " · ")).maxLines(1)
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(last, id: \.self) { Text(verbatim: $0).maxLines(1) }
                        }
                    }
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                }
            }
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            if !typeSize.isAccessibilitySize {
                LoadedBar(plates: bar.plates, planned: bar.room, leading: 8).frame(width: 100, height: 76)
            }
            // As wide as Cheer, so every bar in the list lines up.
            if isLink { Chevron().frame(width: typeSize.isAccessibilitySize ? nil : 48) }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
