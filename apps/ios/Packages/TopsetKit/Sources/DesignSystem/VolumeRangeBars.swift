import SwiftUI

/// Weekly hard sets per muscle against that muscle's own band, the range
/// most lifters grow on for it: a green band for the range, the blue bar for
/// the sets, a tick where it was. Every row says where it stands in words with
/// a glyph ("In range", "1.5 to go", "2 over"), so colour only repeats it.
/// Under the band, a hatched orange stretch runs to the band's floor; past its
/// top, the bar turns solid orange. A row whose sets didn't move (a new
/// program, a week plan) draws no tick and no arrow.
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

        /// Where the row's sets sit against its band.
        public var status: Status { Status(after, range: range) }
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
        let most = rows.map { max($0.before, $0.after) }.max() ?? 0
        let highest = rows.map(\.range.upperBound).max() ?? 0
        return max(10, (max(highest * 1.25, most) / 10).rounded(.up) * 10)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            ForEach(rows) { row in
                VStack(alignment: .leading, spacing: 7) {
                    HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                        Text(verbatim: row.name).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                        Spacer(minLength: Space.s2)
                        status(row.status)
                        value(row)
                    }
                    track(row).frame(height: 10)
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
                Image(glyph: "arrow.right").font(.caption2.weight(.bold)).foregroundStyle(Palette.ink)
            }
            Text(verbatim: Self.decimalString(row.after)).foregroundStyle(Palette.ink)
        }
        .font(.system(.callout, design: .rounded, weight: .bold))
        .monospacedDigit()
    }

    private func status(_ status: Status) -> some View {
        HStack(spacing: 3) {
            Image(glyph: status.glyph).font(.caption2.weight(.heavy))
            Text(verbatim: status.words)
        }
        .font(.topsetFootnote.weight(.semibold))
        .foregroundStyle(status.color)
    }

    private func track(_ row: Row) -> some View {
        let range = row.range
        return GeometryReader { proxy in
            let width = proxy.size.width
            let x = { (value: Double) in width * min(value, top) / top }
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.fillControl)
                Rectangle().fill(Palette.statusUp.opacity(0.16))
                    .overlay(alignment: .leading) { bandEdge }
                    .overlay(alignment: .trailing) { bandEdge }
                    .frame(width: x(range.upperBound) - x(range.lowerBound))
                    .offset(x: x(range.lowerBound))
                Capsule().fill(Palette.accentText).frame(width: max(6, x(min(row.after, range.upperBound))))
                if row.after < range.lowerBound {
                    Hatch()
                        .stroke(Palette.attention, lineWidth: 2)
                        .opacity(0.75)
                        .frame(width: x(range.lowerBound) - x(row.after))
                        .clipShape(.rect(bottomTrailingRadius: 5, topTrailingRadius: 5))
                        .offset(x: x(row.after))
                }
                if row.after > range.upperBound {
                    Rectangle().fill(Palette.attention)
                        .frame(width: x(row.after) - x(range.upperBound))
                        .clipShape(.rect(bottomTrailingRadius: 5, topTrailingRadius: 5))
                        .offset(x: x(range.upperBound))
                }
                if row.before != row.after {
                    Capsule().fill(Palette.ink.opacity(0.55)).frame(width: 3, height: 18).offset(x: x(row.before) - 1.5)
                }
            }
        }
    }

    private var bandEdge: some View {
        Rectangle().fill(Palette.statusUp.opacity(0.55)).frame(width: 1.5)
    }

    private var scale: some View {
        GeometryReader { proxy in
            ForEach(marks, id: \.self) { mark in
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

    /// 0, 5, 10, 15, 20 on a short scale; every 10 on a longer one.
    private var marks: [Double] {
        Array(stride(from: 0, through: top, by: top <= 20 ? 5 : 10))
    }

    private func accessibility(_ row: Row) -> String {
        let band = "\(Self.decimalString(row.range.lowerBound)) to \(Self.decimalString(row.range.upperBound))"
        let place =
            switch row.status {
            case .inRange: "in the \(band) range"
            default: "\(row.status.words), range \(band)"
            }
        let now = "\(row.name), \(Self.decimalString(row.after)) sets a week, \(place)"
        return row.before == row.after ? now : "\(now), was \(Self.decimalString(row.before))"
    }

    /// "24", "24.5".
    static func decimalString(_ value: Double) -> String {
        value.rounded() == value ? String(Int(value)) : String(format: "%.1f", value)
    }
}

#Preview {
    VolumeRangeBars(
        [
            .init("Back", before: 14, after: 18, range: 10...16), .init("Quads", before: 10, after: 12, range: 8...14),
            .init("Hamstrings", before: 5, after: 5, range: 6...12),
        ]
    )
    .padding()
    .background(Palette.bg)
}
