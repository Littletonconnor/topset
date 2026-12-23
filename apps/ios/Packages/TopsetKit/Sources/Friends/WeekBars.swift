import DesignSystem
import SwiftUI

/// A bar each, side by side on Today: the lifter's, then whoever trained
/// last. Three at most, so the card is one height however many friends there are.
struct WeekBars: View {
    static let shown = 3

    let bars: [PersonBar]

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: Space.s3) {
                ForEach(bars.prefix(Self.shown)) { words($0, alignment: .leading) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Space.s4)
        } else {
            HStack(alignment: .top, spacing: 0) {
                ForEach(bars.prefix(Self.shown)) { bar in
                    VStack(spacing: Space.s1) {
                        LoadedBar(plates: bar.plates, planned: bar.room, leading: 14).frame(height: 72)
                        words(bar, alignment: .center)
                    }
                    .frame(maxWidth: 144)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func words(_ bar: PersonBar, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            Text(verbatim: bar.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
            Text(verbatim: bar.count)
                .font(.topsetFootnote)
                .monospacedDigit()
                .foregroundStyle(Palette.ink2)
                .contentTransition(.numericText(value: Double(bar.done)))
                .motion(.number, value: bar.done)
        }
        .maxLines(1)
    }
}
