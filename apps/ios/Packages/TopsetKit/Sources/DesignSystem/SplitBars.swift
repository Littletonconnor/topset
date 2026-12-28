import SwiftUI

/// A run's or walk's splits in one card, a bar each, the fastest whole one
/// full. Gold marks only a split that is the lifter's best ever. The finished run and a past one draw their splits with it.
public struct SplitBars: View {
    /// One split, already in words.
    public struct Row {
        let label: String
        let share: Double
        let isBest: Bool
        let time: String
        /// The split's average heart rate, "152 bpm"; nil leaves it out.
        let heartRate: String?

        /// - Parameters:
        ///   - label: "1", or "0.42 mi" for a shorter last split.
        ///   - share: how full the bar is, 0 to 1.
        ///   - isBest: the fastest mile or km the lifter has logged.
        ///   - time: "8:12".
        public init(label: String, share: Double, isBest: Bool, time: String, heartRate: String? = nil) {
            self.label = label
            self.share = share
            self.isBest = isBest
            self.time = time
            self.heartRate = heartRate
        }
    }

    private let rows: [Row]

    public init(_ rows: [Row]) { self.rows = rows }

    public var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s2) {
                HStack {
                    Text("Splits").font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Spacer()
                    if rows.contains(where: \.isBest) {
                        Text("New best in gold").font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                ForEach(Array(rows.enumerated()), id: \.offset) { place, row in
                    HStack(spacing: Space.s3) {
                        Text(verbatim: row.label).font(.topsetFootnote)
                            .foregroundStyle(Palette.ink2).frame(minWidth: 28, alignment: .leading)
                        Capsule().fill(Palette.track).frame(height: 8)
                            .overlay(alignment: .leading) {
                                GeometryReader { proxy in
                                    // Each fills as the card opens, the first mile first.
                                    Arriving { progress in
                                        Capsule()
                                            .fill(row.isBest ? Palette.recordShape : Palette.accent)
                                            .frame(
                                                width: proxy.size.width * row.share
                                                    * Turns.share(place, of: rows.count, at: progress))
                                    }
                                }
                            }
                        if let heartRate = row.heartRate {
                            Text(verbatim: heartRate).font(.topsetFootnote).monospacedDigit()
                                .foregroundStyle(Palette.dataHRV)
                        }
                        Text(verbatim: row.time).font(.topsetBody).monospacedDigit()
                            .foregroundStyle(Palette.ink).frame(minWidth: 52, alignment: .trailing)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}

#Preview {
    SplitBars([
        .init(label: "1", share: 0.9, isBest: false, time: "9:32", heartRate: "148 bpm"),
        .init(label: "2", share: 1, isBest: true, time: "8:41", heartRate: "156 bpm"),
        .init(label: "0.42 mi", share: 0.42, isBest: false, time: "3:50", heartRate: "158 bpm"),
    ])
    .padding()
    .background(Palette.bg)
}
