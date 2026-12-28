import SwiftUI

/// A few weeks of cardio on the land: a chunky bar a week with its amount on
/// it, its first day on the ground, and the lifter running along the last one.
public struct WeekBars: View {
    public struct Week: Hashable, Sendable {
        let amount: Double
        /// "12".
        let label: String
        /// Its first day: "Dec 21".
        let day: String

        public init(amount: Double, label: String, day: String) {
            self.amount = amount
            self.label = label
            self.day = day
        }
    }

    private let weeks: [Week]
    private let symbol: String
    private let light: TrailLight

    public nonisolated static let height: CGFloat = 200

    /// - Parameters:
    ///   - weeks: oldest first.
    ///   - symbol: who stands on the last one, such as `figure.run`.
    public init(_ weeks: [Week], symbol: String, light: TrailLight = .init(at: .now)) {
        self.weeks = weeks
        self.symbol = symbol
        self.light = light
    }

    public var body: some View {
        GeometryReader { proxy in
            Arriving { progress in
                let shape = WeekBarsShape(size: proxy.size, amounts: weeks.map(\.amount), grown: progress)
                ZStack(alignment: .topLeading) {
                    Canvas { context, _ in paint(shape, in: context) }
                    ForEach(Array(weeks.enumerated()), id: \.offset) { index, week in
                        if week.amount > 0 {
                            Text(verbatim: week.label)
                                .font(.topsetHeadline)
                                .monospacedDigit()
                                .foregroundStyle(shape.holdsLabel(index) ? Palette.onAccent : light.ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .frame(width: shape.bar(index).width)
                                .position(x: shape.bar(index).midX, y: shape.label(index))
                        }
                        Text(verbatim: week.day)
                            .font(.topsetFootnote.weight(.semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(width: shape.step - 2)
                            .position(x: shape.bar(index).midX, y: proxy.size.height - WeekBarsShape.ground / 2)
                    }
                    Image(systemName: symbol)
                        .font(.topsetSymbolEmpty)
                        .onSky(light)
                        .position(shape.runner)
                }
                .inFixedShape()
            }
        }
        .frame(height: Self.height)
        .clipped()
        // The words over it say where the weeks went from and to.
        .accessibilityHidden(true)
    }

    private func paint(_ shape: WeekBarsShape, in context: GraphicsContext) {
        let size = shape.size
        let sun = CGRect(center: CGPoint(x: shape.runner.x, y: shape.runner.y + 8), radius: 32)
        let painter = LandPainter(size: size, light: light, sun: sun, plate: light.wordPlate)
        painter.sky(bands: light.wordSky, in: context)
        painter.mountains(.init(peaks: LandPainter.far, inks: light.far, foot: size.height), in: context)
        painter.haze(foot: size.height * 0.9, height: size.height * 0.5, opacity: 0.55, in: context)
        for week in weeks.indices where weeks[week].amount > 0 {
            track(shape.bar(week), isLabelled: shape.holdsLabel(week), in: context)
        }
        let floor = CGRect(x: 0, y: size.height - WeekBarsShape.ground, width: size.width, height: WeekBarsShape.ground)
        context.fill(Path(floor), with: .color(light.ground))
        painter.grain(in: context)
    }

    /// A week's bar as a straight of running track: lit along its top and its near side, with its lanes marked.
    private func track(_ bar: CGRect, isLabelled: Bool, in context: GraphicsContext) {
        let outline = Path(roundedRect: bar, cornerRadius: 8)
        context.fill(
            outline,
            with: .linearGradient(
                Gradient(colors: [0x2E8BFA, 0x0E72EA, 0x0A5FD0].map(TrailLight.color)), startPoint: bar.origin,
                endPoint: CGPoint(x: bar.maxX, y: bar.minY)))
        var lit = context
        lit.clip(to: outline)
        let top = bar.minY + (isLabelled ? 34 : 6)
        for share in [1, 2] as [CGFloat] {
            let x = bar.minX + bar.width * share / 3
            lit.fill(
                Path(CGRect(x: x - 0.6, y: top, width: 1.2, height: max(0, bar.maxY - top))),
                with: LandPainter.down([.white.opacity(0), .white.opacity(0.5)], from: top, to: top + 26))
        }
        lit.fill(
            Path(roundedRect: bar.insetBy(dx: 6, dy: 0).offsetBy(dx: 0, dy: 1.4), cornerRadius: 1)
                .intersection(Path(CGRect(x: bar.minX, y: bar.minY, width: bar.width, height: 2.8))),
            with: .color(.white.opacity(0.5)))
    }
}

/// Where each week's bar stands, and what is on it.
struct WeekBarsShape {
    let size: CGSize
    let amounts: [Double]
    /// How far the bars have come up, from 0 to 1.
    var grown = 1.0

    /// The strip the dates stand on.
    static let ground: CGFloat = 30
    private static let edge: CGFloat = 10
    /// Sky kept clear over the tallest bar for the runner.
    private static let sky: CGFloat = 62
    /// Under this height a bar's amount stands over it.
    private static let labelRoom: CGFloat = 34

    var step: CGFloat { (size.width - Self.edge * 2) / CGFloat(max(amounts.count, 1)) }
    private var foot: CGFloat { size.height - Self.ground }

    /// Its feet reach past the ground's edge, so they are square.
    func bar(_ week: Int) -> CGRect {
        let height =
            (foot - Self.sky) * CGFloat(amounts[week] / max(amounts.max() ?? 0, 1))
            * CGFloat(Turns.share(week, of: amounts.count, at: grown))
        let width = step * 0.78
        return CGRect(
            x: Self.edge + step * CGFloat(week) + (step - width) / 2, y: foot - height, width: width, height: height + 8
        )
    }

    func holdsLabel(_ week: Int) -> Bool { foot - bar(week).minY >= Self.labelRoom }

    /// The middle of a bar's amount.
    func label(_ week: Int) -> CGFloat { bar(week).minY + (holdsLabel(week) ? 17 : -13) }

    /// On top of the last week, clear of an amount that stands there too.
    var runner: CGPoint {
        guard let last = amounts.indices.last else { return CGPoint(x: size.width / 2, y: foot - 22) }
        let isUnder = amounts[last] > 0 && !holdsLabel(last)
        return CGPoint(x: bar(last).midX, y: bar(last).minY - (isUnder ? 44 : 22))
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach(TrailLight.allCases, id: \.self) { light in
            WeekBars(
                [12, 11, 0, 12, 17, 21].enumerated().map { index, miles in
                    .init(amount: miles, label: "\(Int(miles))", day: "Dec \(index * 5 + 1)")
                }, symbol: "figure.run", light: light)
        }
    }
    .padding()
}
