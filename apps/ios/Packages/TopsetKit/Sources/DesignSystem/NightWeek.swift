import SwiftUI

/// The last seven nights of sleep on the trailing side of a night sky, words
/// going on the other: a bar for each night, last night's white, with a dashed
/// top for what is missing against the usual. With nothing recorded, seven
/// dashed bars show what will be. It says nothing to VoiceOver: the words
/// beside it do.
public struct NightWeek: View {
    private let nights: [Double?]
    private let usual: Double?
    private let letters: [String]
    private let isSmall: Bool

    /// The strip the letters stand on.
    private static let ground: CGFloat = 30

    /// - Parameters:
    ///   - nights: minutes asleep, oldest first; nil where nothing was recorded.
    ///   - usual: minutes the lifter usually sleeps.
    ///   - letters: each night's weekday.
    ///   - isSmall: a tile, with bars alone.
    public init(_ nights: [Double?], usual: Double?, letters: [String] = [], isSmall: Bool = false) {
        self.nights = nights
        self.usual = usual
        self.letters = letters
        self.isSmall = isSmall
    }

    public var body: some View {
        Canvas { context, size in
            paint(shape(size), in: context)
        }
        .accessibilityHidden(true)
    }

    private var isEmpty: Bool { nights.allSatisfy { $0 == nil } }

    private func shape(_ size: CGSize) -> NightBarsShape {
        // With nothing recorded the bars to come are all one height.
        NightBarsShape(
            size: size, nights: isEmpty ? nights.map { _ in 1 } : nights, usual: isEmpty ? nil : usual,
            leading: isSmall ? 6 : size.width * 0.525, trailing: isSmall ? 6 : NightBarsShape.edge,
            foot: isSmall ? 8 : Self.ground, sky: isSmall ? 14 : 24)
    }

    private func paint(_ shape: NightBarsShape, in context: GraphicsContext) {
        let size = shape.size
        let light = TrailLight.night
        let moon = CGRect(
            center: CGPoint(x: size.width * 0.2, y: size.height * 0.82), radius: isSmall ? 0 : size.height * 0.2)
        let ground = size.height - shape.foot
        let painter = LandPainter(size: size, light: light, sun: moon)
        painter.sky(in: context)
        painter.mountains(.init(peaks: LandPainter.farLow, inks: light.far, foot: size.height), in: context)
        painter.haze(foot: ground, height: size.height * 0.3, opacity: 0.5, in: context)
        if isEmpty {
            for night in nights.indices {
                if let bar = shape.bar(night) { shape.dash(bar, in: context) }
            }
        } else {
            shape.paint(last: [.white, light.plate.face], in: context)
        }
        context.fill(
            Path(CGRect(x: 0, y: ground, width: size.width, height: shape.foot)), with: .color(light.ground))
        for (night, letter) in letters.enumerated() where nights.indices.contains(night) && !isSmall {
            context.draw(
                Text(verbatim: letter).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white),
                at: CGPoint(x: shape.middle(of: night), y: ground + shape.foot / 2))
        }
        painter.grain(in: context)
    }
}

#Preview {
    VStack {
        NightWeek(
            [428, 405, 440, 372, nil, 418, 460], usual: 420, letters: ["F", "S", "S", "M", "T", "W", "T"]
        )
        .frame(height: 176)
        NightWeek(Array(repeating: nil, count: 7), usual: nil).frame(height: 176)
        NightWeek([405, 440, 372, 460], usual: 420, isSmall: true).frame(width: 56, height: 56)
    }
    .padding()
}
