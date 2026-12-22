import SwiftUI

/// Weekly hard sets per muscle against the range most lifters grow on for
/// that muscle. Each row says where it stands in words with a symbol: "In
/// range" in green, "2 to go" or "3 over" in orange, so colour only repeats
/// what the words say. The track shades the muscle's band, draws the sets in
/// blue, hatches the stretch still to go below the band, and fills what runs
/// past it in orange. A row whose sets moved also shows a tick where it was.
/// Why the bands sit where they do lives in `InfoTopic.weeklySets`.
public struct VolumeRangeBars: View {
    public struct Row: Hashable, Sendable, Identifiable {
        let name: String
        let before: Double
        let after: Double
        /// The weekly sets most lifters grow on for this muscle.
        let range: ClosedRange<Double>
        public var id: String { name }

        public init(_ name: String, before: Double, after: Double, range: ClosedRange<Double>) {
            self.name = name
            self.before = before
            self.after = after
            self.range = range
        }
    }

    private let rows: [Row]
    private let framed: Bool

    /// - Parameter framed: false inside a List row, which brings its own card.
    public init(_ rows: [Row], framed: Bool = true) {
        self.rows = rows
        self.framed = framed
    }

    /// Whether any row moved, so the key explains the before tick.
    private var compares: Bool { rows.contains { $0.before != $0.after } }

    private var top: Double {
        RangeBar.top(sets: rows.map { max($0.before, $0.after) }, ranges: rows.map(\.range))
    }

    private func compares(_ row: Row) -> Double? { row.before == row.after ? nil : row.before }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            ForEach(rows) { row in
                VStack(alignment: .leading, spacing: 7) {
                    HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                        Text(verbatim: row.name).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                        Spacer(minLength: Space.s2)
                        StandingLabel(Standing(row))
                        value(row)
                    }
                    RangeBar(sets: row.after, range: row.range, top: top, before: compares(row)).frame(height: 10)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: accessibility(row)))
            }
            scale
            if compares {
                Label {
                    Text("Before")
                } icon: {
                    Capsule().fill(Palette.ink.opacity(0.55)).frame(width: 3, height: 14)
                }
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .accessibilityHidden(true)
            }
        }
        .padding(framed ? Space.s4 : 0)
        .padding(.vertical, framed ? 0 : Space.s2)
        .background(framed ? Palette.surface1 : .clear, in: .rect(cornerRadius: Radius.xl))
    }

    private func value(_ row: Row) -> some View {
        HStack(spacing: 3) {
            if row.before != row.after {
                Text(verbatim: Self.decimalString(row.before)).foregroundStyle(Palette.ink2)
                Image(systemName: "arrow.right").font(.caption2.weight(.bold)).foregroundStyle(Palette.ink)
            }
            Text(verbatim: Self.decimalString(row.after)).foregroundStyle(Palette.ink)
        }
        .font(.system(.callout, design: .rounded, weight: .bold))
        .monospacedDigit()
    }

    private var scale: some View {
        GeometryReader { proxy in
            ForEach([0, top / 2, top], id: \.self) { mark in
                Text(verbatim: Self.decimalString(mark))
                    .font(.system(.caption2, design: .rounded, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
                    .fixedSize()
                    .position(x: min(max(proxy.size.width * mark / top, 6), proxy.size.width - 8), y: 7)
            }
        }
        .frame(height: 14)
        .accessibilityHidden(true)
    }

    private func accessibility(_ row: Row) -> String {
        let now = RangeHeading.spoken(row.name, sets: row.after, range: row.range)
        return row.before == row.after ? now : "\(now), was \(Self.decimalString(row.before))"
    }

    /// "24", "24.5".
    static func decimalString(_ value: Double) -> String {
        value.rounded() == value ? String(Int(value)) : String(format: "%.1f", value)
    }
}

/// Where a row's sets stand against its band, in the words the row shows.
struct Standing: Equatable {
    let inRange: Bool
    let words: String
    let systemImage: String

    init(_ row: VolumeRangeBars.Row) {
        self.init(sets: row.after, range: row.range)
    }

    init(sets: Double, range: ClosedRange<Double>) {
        if sets < range.lowerBound {
            inRange = false
            words = String(localized: "\(VolumeRangeBars.decimalString(range.lowerBound - sets)) to go")
            systemImage = "arrow.up"
        } else if sets > range.upperBound {
            inRange = false
            words = String(localized: "\(VolumeRangeBars.decimalString(sets - range.upperBound)) over")
            systemImage = "arrow.down"
        } else {
            inRange = true
            words = String(localized: "In range")
            systemImage = "checkmark"
        }
    }
}

#Preview {
    VolumeRangeBars(
        [
            .init("Back", before: 14, after: 18, range: 10...16),
            .init("Quads", before: 10, after: 12, range: 8...14),
            .init("Hamstrings", before: 4, after: 4, range: 6...12),
            .init("Arms", before: 14, after: 18, range: 16...28),
        ]
    )
    .padding()
    .background(Palette.bg)
}
