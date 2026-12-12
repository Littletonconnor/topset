import SwiftUI

/// Weekly hard sets per muscle against the range most lifters grow on: a
/// shaded band for the range, a tick where it was, the bar where it goes,
/// and anything past the range in the caution colour. A row outside the range
/// says so in words ("Over 20", "Under 10"), so colour is never the only
/// signal. A row whose sets didn't move (a new program, a week plan) draws no
/// tick and no arrow, and the key drops "Before" when no row has one.
public struct VolumeRangeBars: View {
    public struct Row: Hashable, Sendable, Identifiable {
        let name: String
        let before: Double
        let after: Double
        public var id: String { name }

        public init(_ name: String, before: Double, after: Double) {
            self.name = name
            self.before = before
            self.after = after
        }
    }

    private let rows: [Row]
    private let range: ClosedRange<Double>
    private let framed: Bool

    /// - Parameter framed: false inside a List row, which brings its own card.
    public init(_ rows: [Row], range: ClosedRange<Double>, framed: Bool = true) {
        self.rows = rows
        self.range = range
        self.framed = framed
    }

    /// Whether any row moved, so the key explains the before tick.
    private var compares: Bool { rows.contains { $0.before != $0.after } }

    private var top: Double {
        let most = rows.map { max($0.before, $0.after) }.max() ?? 0
        return max(range.upperBound * 1.5, (most / 5).rounded(.up) * 5)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            ForEach(rows) { row in
                VStack(alignment: .leading, spacing: 7) {
                    HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                        Text(verbatim: row.name).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                        Spacer(minLength: Space.s2)
                        if let flag = flag(row.after) {
                            Text(verbatim: flag)
                                .font(.topsetFootnote.weight(.semibold))
                                .foregroundStyle(Palette.caution)
                        }
                        value(row)
                    }
                    track(row).frame(height: 10)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: accessibility(row)))
            }
            scale
            HStack(spacing: Space.s4) {
                Label {
                    Text(verbatim: "\(decimalString(range.lowerBound))–\(decimalString(range.upperBound)) a week")
                } icon: {
                    RoundedRectangle(cornerRadius: 3).fill(Palette.fillControlStrong).frame(width: 18, height: 10)
                }
                if compares {
                    Label {
                        Text("Before")
                    } icon: {
                        Capsule().fill(Palette.ink.opacity(0.55)).frame(width: 3, height: 14)
                    }
                }
            }
            .font(.topsetFootnote)
            .foregroundStyle(Palette.ink2)
            .accessibilityHidden(true)
        }
        .padding(framed ? Space.s4 : 0)
        .padding(.vertical, framed ? 0 : Space.s2)
        .background(framed ? Palette.surface1 : .clear, in: .rect(cornerRadius: Radius.xl))
    }

    private func value(_ row: Row) -> some View {
        HStack(spacing: 3) {
            if row.before != row.after {
                Text(verbatim: decimalString(row.before)).foregroundStyle(Palette.ink3)
                Image(systemName: "arrow.right").font(.caption2.weight(.bold)).foregroundStyle(Palette.ink)
            }
            Text(verbatim: decimalString(row.after)).foregroundStyle(Palette.ink)
        }
        .font(.system(.callout, design: .rounded, weight: .bold))
        .monospacedDigit()
    }

    private func track(_ row: Row) -> some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let x = { (value: Double) in width * min(value, top) / top }
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.fillControl)
                Rectangle().fill(Palette.fillControlStrong)
                    .frame(width: x(range.upperBound) - x(range.lowerBound))
                    .offset(x: x(range.lowerBound))
                Capsule().fill(Palette.accentText).frame(width: max(6, x(min(row.after, range.upperBound))))
                if row.after > range.upperBound {
                    Rectangle().fill(Palette.caution)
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

    private var scale: some View {
        GeometryReader { proxy in
            ForEach([0, range.lowerBound, range.upperBound, top], id: \.self) { mark in
                Text(verbatim: decimalString(mark))
                    .font(.system(.caption2, design: .rounded, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink3)
                    .fixedSize()
                    .position(x: min(max(proxy.size.width * mark / top, 6), proxy.size.width - 8), y: 7)
            }
        }
        .frame(height: 14)
        .accessibilityHidden(true)
    }

    /// "Over 20" or "Under 10"; nil inside the range, which needs no word.
    private func flag(_ sets: Double) -> String? {
        if sets > range.upperBound { return "Over \(decimalString(range.upperBound))" }
        if sets < range.lowerBound { return "Under \(decimalString(range.lowerBound))" }
        return nil
    }

    private func accessibility(_ row: Row) -> String {
        let band = "\(decimalString(range.lowerBound)) to \(decimalString(range.upperBound))"
        let place = flag(row.after)?.lowercased() ?? "in the \(band) range"
        let now = "\(row.name), \(decimalString(row.after)) sets a week, \(place)"
        return row.before == row.after ? now : "\(now), was \(decimalString(row.before))"
    }

    /// "24", "24.5".
    private func decimalString(_ value: Double) -> String {
        value.rounded() == value ? String(Int(value)) : String(format: "%.1f", value)
    }
}

#Preview {
    VolumeRangeBars(
        [
            .init("Back", before: 24, after: 27), .init("Quads", before: 13, after: 14),
            .init("Chest", before: 16, after: 16),
        ],
        range: 10...20
    )
    .padding()
    .background(Palette.bg)
}
