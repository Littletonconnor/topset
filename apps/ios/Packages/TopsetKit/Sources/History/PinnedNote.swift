import DesignSystem
import SwiftUI

/// The note pinned to an exercise, "Seat 4, pin 6".
struct PinnedNote: View {
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
            Image(systemName: "pin").foregroundStyle(Palette.ink3)
            Text(verbatim: text)
        }
        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
        .accessibilityElement(children: .combine)
    }
}
