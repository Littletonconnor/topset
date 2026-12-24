import DesignSystem
import SwiftUI

/// Someone with a bar: their face, how much of their own plan they have done,
/// and the bar. In the largest text the bar makes way for the words, which hold its count.
struct PersonBarRow: View {
    let bar: PersonBar
    /// What they did last and when, under the count.
    let last: [String]
    let onOpen: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: onOpen) { label }
            .buttonStyle(.plain)
            .padding(.horizontal, Space.s4)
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
            Chevron()
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
