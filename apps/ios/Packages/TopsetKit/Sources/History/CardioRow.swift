import DesignSystem
import SwiftUI

/// A piece or a day of cardio in a list: who does it, what it was over when, then how
/// far or how long with a second figure under it, at the row's end, or under the words at the
/// largest text. A new best has the gold star.
struct CardioRow: View {
    let entry: CardioEntry

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(entry.exerciseID, size: 44)
            SideBySide(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: Space.s1) {
                        Text(verbatim: entry.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        if entry.isBest { NewBestMark(.star) }
                    }
                    if !entry.when.isEmpty {
                        Text(verbatim: entry.when).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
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
