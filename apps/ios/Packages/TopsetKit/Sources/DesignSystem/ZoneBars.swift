import SwiftUI

/// How long a piece of cardio was in each heart rate zone, a bar each, the
/// hardest first. The finished page and a past one both use it.
public struct ZoneBars: View {
    /// One zone, already in words.
    public struct Row {
        let zone: Int
        let share: Double
        let time: String

        /// - Parameters:
        ///   - share: how full the bar is, 0 to 1.
        ///   - time: "16 min".
        public init(zone: Int, share: Double, time: String) {
            self.zone = zone
            self.share = share
            self.time = time
        }
    }

    private let rows: [Row]

    public init(_ rows: [Row]) { self.rows = rows }

    public var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text("Time in each zone").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Arriving { progress in grid(progress) }
            }
        }
    }

    /// Each bar fills as the card opens, the hardest first.
    private func grid(_ progress: Double) -> some View {
        Grid(alignment: .leading, horizontalSpacing: Space.s3, verticalSpacing: Space.s2) {
            ForEach(Array(rows.enumerated()), id: \.element.zone) { place, row in
                GridRow {
                    Text("Zone \(row.zone)").foregroundStyle(Palette.ink)
                    GeometryReader { proxy in
                        let full = max(row.share > 0 ? 2 : 0, proxy.size.width * row.share)
                        UnevenRoundedRectangle(bottomTrailingRadius: 4, topTrailingRadius: 4)
                            .fill(Palette.dataHRV)
                            .frame(width: full * Turns.share(place, of: rows.count, at: progress))
                    }
                    .frame(height: 8)
                    Text(verbatim: row.time).monospacedDigit().foregroundStyle(Palette.ink2)
                        .gridColumnAlignment(.trailing)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .font(.topsetFootnote)
    }
}

#Preview {
    ZoneBars([
        .init(zone: 5, share: 0.24, time: "4 min"), .init(zone: 4, share: 0.94, time: "16 min"),
        .init(zone: 3, share: 1, time: "17 min"), .init(zone: 2, share: 0.35, time: "6 min"),
        .init(zone: 1, share: 0.12, time: "2 min"),
    ])
    .padding()
    .background(Palette.bg)
}
