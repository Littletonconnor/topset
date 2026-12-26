import DesignSystem
import SwiftUI

/// A piece or a day of cardio in a list: when and what it was, then how far or
/// how long with a second figure under it, at the row's end, or under the day at the
/// largest text.
struct CardioRow: View {
    let entry: CardioEntry

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: Space.s3) {
            SideBySide(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    if !entry.when.isEmpty {
                        Text(verbatim: entry.when).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    }
                    Text(verbatim: entry.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } trailing: {
                VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 2) {
                    if let value = entry.value {
                        Text(verbatim: value).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    }
                    if let under = entry.under {
                        Text(verbatim: under).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
            }
            Chevron()
        }
        .monospacedDigit()
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: HitTarget.min)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
