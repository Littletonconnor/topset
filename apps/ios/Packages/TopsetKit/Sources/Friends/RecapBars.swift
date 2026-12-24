import DesignSystem
import SwiftUI

/// Days trained each week or month as plain bars, the count over each and its
/// week or month under it. A week off keeps its place as a thin line.
struct RecapBars: View {
    struct Bar: Hashable {
        /// "Nov 2", or "N" for a year's November.
        let label: String
        let value: Int
    }

    let bars: [Bar]
    /// The tallest bar's height.
    let height: CGFloat

    private var most: Int { max(1, bars.map(\.value).max() ?? 1) }

    var body: some View {
        HStack(alignment: .bottom, spacing: Space.s2) {
            ForEach(Array(bars.enumerated()), id: \.offset) { _, bar in
                VStack(spacing: Space.s1) {
                    Text(verbatim: bar.value == 0 ? " " : "\(bar.value)")
                        .foregroundStyle(Palette.ink)
                        .monospacedDigit()
                    RoundedRectangle(cornerRadius: Space.s1)
                        .fill(Palette.accent)
                        .opacity(bar.value == 0 ? 0.3 : 1)
                        .frame(height: bar.value == 0 ? 3 : max(6, height * CGFloat(bar.value) / CGFloat(most)))
                    Text(verbatim: bar.label).foregroundStyle(Palette.ink2)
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
            RecapBars.Bar(label: "Nov \($0.offset * 7 + 2)", value: $0.element)
        },
        height: 64
    )
    .padding()
}
