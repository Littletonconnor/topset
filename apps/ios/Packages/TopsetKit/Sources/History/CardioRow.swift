import DesignSystem
import SwiftUI

/// A piece or a day of cardio in a list: when and what it was, then its figure
/// with a second one under it at the row's end, or under the day at the
/// largest text.
struct CardioRow<Under: View>: View {
    let day: String
    let detail: String?
    let value: String?
    @ViewBuilder let under: Under

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: Space.s3) {
            SideBySide(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: day).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    if let detail {
                        Text(verbatim: detail).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } trailing: {
                VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 2) {
                    if let value {
                        Text(verbatim: value).font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
                    }
                    under
                }
            }
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: HitTarget.min)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
