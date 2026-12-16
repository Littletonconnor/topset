import DesignSystem
import SwiftUI

/// A small rounded tag beside a lift's name: "★ Record" in gold, a lift
/// still finding its weight in grey. Markers, so never blue: blue taps.
struct SummaryTag: View {
    let text: String
    var glyph: String?
    var record = false

    var body: some View {
        HStack(spacing: Space.s1) {
            if let glyph { Image(glyph: glyph).font(.topsetMicro) }
            Text(verbatim: text).font(.topsetLabel)
        }
        .foregroundStyle(record ? Palette.record : Palette.ink2)
        .padding(.horizontal, Space.s2)
        .frame(minHeight: 22)
        .background(record ? Palette.record.opacity(0.16) : Palette.fillControl, in: .capsule)
        .fixedSize()
    }
}
