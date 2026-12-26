import SwiftUI

/// Two weeks of sleep under a night sky: a bar for each night, with a dashed
/// top for what is missing against the usual. A night nothing recorded leaves
/// its place empty. It says nothing to VoiceOver: the words beside it do.
public struct NightBars: View {
    private let nights: [Double?]
    private let usual: Double?
    private let dates: (first: String, last: String)

    public nonisolated static let height: CGFloat = 190

    /// - Parameters:
    ///   - nights: minutes asleep, oldest first; nil where nothing was recorded.
    ///   - usual: minutes the lifter usually sleeps.
    ///   - dates: the first night's and the last one's.
    public init(_ nights: [Double?], usual: Double?, dates: (first: String, last: String)) {
        self.nights = nights
        self.usual = usual
        self.dates = dates
    }

    public var body: some View {
        GeometryReader { proxy in
            Canvas { context, size in
                paint(NightBarsShape(size: size, nights: nights, usual: usual), in: context)
            }
            HStack {
                Text(verbatim: dates.first)
                Spacer(minLength: Space.s2)
                Text(verbatim: dates.last)
            }
            .font(.topsetFootnote.weight(.semibold))
            .foregroundStyle(.white)
            .inFixedShape()
            .padding(.horizontal, NightBarsShape.edge)
            .frame(height: NightBarsShape.ground)
            .position(x: proxy.size.width / 2, y: proxy.size.height - NightBarsShape.ground / 2)
        }
        .frame(height: Self.height)
        .clipped()
        .accessibilityHidden(true)
    }

    /// Where the stars are, as shares of the sky.
    private static let stars: [(x: CGFloat, y: CGFloat, radius: CGFloat)] = [
        (0.08, 0.1, 1.2), (0.2, 0.17, 0.9), (0.33, 0.07, 1.1), (0.47, 0.15, 0.9), (0.6, 0.06, 1.2), (0.7, 0.16, 0.8),
        (0.95, 0.19, 1),
    ]

    private func paint(_ shape: NightBarsShape, in context: GraphicsContext) {
        let size = shape.size
        let light = TrailLight.night
        let moon = CGRect(x: size.width - 58, y: 10, width: 30, height: 30)
        let painter = LandPainter(size: size, light: light, sun: moon)
        painter.sky(in: context)
        for star in Self.stars {
            let center = CGPoint(x: star.x * size.width, y: star.y * size.height)
            context.fill(
                Path(ellipseIn: CGRect(center: center, radius: star.radius)), with: .color(.white.opacity(0.85)))
        }
        painter.mountains(.init(peaks: LandPainter.far, inks: light.far, foot: size.height), in: context)
        painter.haze(foot: size.height * 0.9, height: size.height * 0.5, opacity: 0.4, in: context)
        for night in nights.indices {
            if let gap = shape.missing(night) {
                context.stroke(
                    Path(roundedRect: gap.insetBy(dx: 0.75, dy: 0.75), cornerRadius: shape.corner),
                    with: .color(.white.opacity(0.8)), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
            }
            if let bar = shape.bar(night) {
                context.fill(
                    Path(roundedRect: bar, cornerRadius: shape.corner),
                    with: LandPainter.down([Self.lit, Palette.accent], from: bar.minY, to: bar.maxY))
            }
        }
        context.fill(
            Path(
                CGRect(
                    x: 0, y: size.height - NightBarsShape.ground, width: size.width, height: NightBarsShape.ground)),
            with: .color(light.ground))
        painter.grain(in: context)
    }

    /// The top of a bar, under the moon.
    private static let lit = Palette.accent.mix(with: .white, by: 0.35)
}

/// Where each night stands.
struct NightBarsShape {
    let size: CGSize
    let nights: [Double?]
    let usual: Double?

    /// The strip the dates stand on.
    static let ground: CGFloat = 28
    static let edge: CGFloat = 16
    /// Sky kept clear over the tallest bar for the moon.
    private static let sky: CGFloat = 48
    /// Less than this missing isn't worth a dashed top.
    private static let least = 15.0

    private var step: CGFloat { (size.width - Self.edge * 2) / CGFloat(max(nights.count, 1)) }
    private var width: CGFloat { step * 0.72 }
    private var foot: CGFloat { size.height - Self.ground }
    var corner: CGFloat { min(6, width / 3) }

    /// Points for a minute: the longest night, or the usual, just reaches the sky kept clear.
    private var scale: CGFloat {
        let most = max(nights.compactMap(\.self).max() ?? 0, usual ?? 0, 1)
        return (foot - Self.sky) / CGFloat(most)
    }

    func bar(_ night: Int) -> CGRect? { nights[night].map { column(night, minutes: $0) } }

    /// The usual behind a night that fell short of it.
    func missing(_ night: Int) -> CGRect? {
        guard let usual, let slept = nights[night], usual - slept >= Self.least else { return nil }
        return column(night, minutes: usual)
    }

    /// Down past the ground's edge, so its feet are square.
    private func column(_ night: Int, minutes: Double) -> CGRect {
        let height = CGFloat(minutes) * scale
        let left = Self.edge + step * CGFloat(night) + (step - width) / 2
        return CGRect(x: left, y: foot - height, width: width, height: height + corner)
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        NightBars(
            [410, 340, 350, 335, 345, 360, 350, nil, 340, 355, 330, 345, 365, 350], usual: 420,
            dates: ("Dec 14", "Dec 27"))
        NightBars([430, 425, 410, 440, 420, 415, 435], usual: nil, dates: ("Dec 21", "Dec 27"))
    }
    .padding()
}
