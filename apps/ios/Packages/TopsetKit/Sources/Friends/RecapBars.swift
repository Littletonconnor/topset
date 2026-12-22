import DesignSystem
import Store
import SwiftUI

/// Days trained each week or month as plain bars, the count over each and its
/// week or month under it, the same on the recap and on its share card. A week
/// off keeps its place as a thin line.
struct RecapBars: View {
    let bars: [ShareMoment.Bar]
    /// The tallest bar's height.
    let height: CGFloat
    var fill: Color = Palette.accent
    var ink: Color = Palette.ink
    var quiet: Color = Palette.ink2

    private var most: Int { max(1, bars.map(\.value).max() ?? 1) }

    var body: some View {
        HStack(alignment: .bottom, spacing: Space.s2) {
            ForEach(Array(bars.enumerated()), id: \.offset) { _, bar in
                VStack(spacing: Space.s1) {
                    Text(verbatim: bar.value == 0 ? " " : "\(bar.value)")
                        .foregroundStyle(ink)
                        .monospacedDigit()
                    RoundedRectangle(cornerRadius: Space.s1)
                        .fill(fill)
                        .opacity(bar.value == 0 ? 0.3 : 1)
                        .frame(height: bar.value == 0 ? 3 : max(6, height * CGFloat(bar.value) / CGFloat(most)))
                    Text(verbatim: bar.label).foregroundStyle(quiet)
                }
                .font(.topsetLabel)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .inFixedShape()
                .frame(maxWidth: .infinity)
            }
        }
    }
}

#Preview {
    RecapBars(
        bars: [3, 3, 4, 0, 2].enumerated().map {
            ShareMoment.Bar(label: "Nov \($0.offset * 7 + 2)", value: $0.element)
        },
        height: 64
    )
    .padding()
}
