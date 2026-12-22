import SwiftUI

/// Weekly sets against the range a muscle grows on, as one bar: the range
/// shaded, the sets in blue, the stretch still to go below it hatched, and
/// what runs past it in orange. The words beside it say the same thing.
public struct RangeBar: View {
    private let sets: Double
    private let range: ClosedRange<Double>
    private let top: Double
    private let before: Double?

    /// - Parameters:
    ///   - top: the sets the bar ends at, the same for every bar on a screen.
    ///   - before: where the sets were, marked with a tick; nil when they held.
    public init(sets: Double, range: ClosedRange<Double>, top: Double, before: Double? = nil) {
        self.sets = sets
        self.range = range
        self.top = max(top, 1)
        self.before = before
    }

    /// The round number every bar ends at, past the highest range and the most sets.
    public static func top(sets: [Double], ranges: [ClosedRange<Double>]) -> Double {
        let highest = ranges.map(\.upperBound).max() ?? 0
        return max(10, (max(highest * 1.25, sets.max() ?? 0) / 10).rounded(.up) * 10)
    }

    public var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let x = { (value: Double) in width * min(value, top) / top }
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.fillControl)
                band.frame(width: x(range.upperBound) - x(range.lowerBound)).offset(x: x(range.lowerBound))
                if sets < range.lowerBound {
                    Hatch()
                        .stroke(Palette.attention.opacity(0.8), lineWidth: 1.5)
                        .clipShape(.rect(bottomTrailingRadius: 5, topTrailingRadius: 5))
                        .frame(width: x(range.lowerBound) - x(sets))
                        .offset(x: x(sets))
                }
                if sets > 0 {
                    Capsule().fill(Palette.accentText).frame(width: max(6, x(min(sets, range.upperBound))))
                }
                if sets > range.upperBound {
                    Rectangle().fill(Palette.attention)
                        .frame(width: x(sets) - x(range.upperBound))
                        .clipShape(.rect(bottomTrailingRadius: 5, topTrailingRadius: 5))
                        .offset(x: x(range.upperBound))
                }
                if let before {
                    Capsule().fill(Palette.ink.opacity(0.55)).frame(width: 3, height: 18).offset(x: x(before) - 1.5)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var band: some View {
        Rectangle().fill(Palette.statusUp.opacity(0.18))
            .overlay(alignment: .leading) { edge }
            .overlay(alignment: .trailing) { edge }
    }

    private var edge: some View { Rectangle().fill(Palette.statusUp.opacity(0.5)).frame(width: 1.5) }
}

/// A muscle's name with where its sets stand: "Back", "1.5 to go". The two
/// go one under another at the largest text sizes.
public struct RangeHeading: View {
    private let name: String
    private let standing: Standing

    public init(_ name: String, sets: Double, range: ClosedRange<Double>) {
        self.name = name
        standing = Standing(sets: sets, range: range)
    }

    public var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                title.lineLimit(1)
                Spacer(minLength: Space.s2)
                StandingLabel(standing).lineLimit(1)
            }
            VStack(alignment: .leading, spacing: 2) {
                title
                StandingLabel(standing)
            }
        }
    }

    private var title: some View { Text(verbatim: name).font(.topsetBody).foregroundStyle(Palette.ink) }

    /// "Back, 8.5 sets a week, 1.5 to go, for a 10 to 16 range".
    public static func spoken(_ name: String, sets: Double, range: ClosedRange<Double>) -> String {
        let text = VolumeRangeBars.decimalString
        let band = "\(text(range.lowerBound)) to \(text(range.upperBound))"
        let state = Standing(sets: sets, range: range)
        let place = state.inRange ? "in its \(band) range" : "\(state.words), for a \(band) range"
        return "\(name), \(text(sets)) sets a week, \(place)"
    }
}

/// "✓ In range", "↑ 2 to go", "↓ 3 over": the state in words, a symbol beside
/// them, green only when in range and orange otherwise.
struct StandingLabel: View {
    let state: Standing

    init(_ state: Standing) { self.state = state }

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: state.systemImage).font(.caption2.weight(.bold))
            Text(verbatim: state.words)
        }
        .font(.topsetFootnote.weight(.semibold))
        .foregroundStyle(state.inRange ? Palette.statusUp : Palette.attention)
    }
}

/// Diagonal stripes, for the sets still to go below a band.
nonisolated private struct Hatch: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let step: CGFloat = 4
        var x = rect.minX - rect.height
        while x < rect.maxX {
            path.move(to: CGPoint(x: x, y: rect.maxY))
            path.addLine(to: CGPoint(x: x + rect.height, y: rect.minY))
            x += step
        }
        return path
    }
}
