import SwiftUI

/// What a kind of cardio is done on, close up: the route a walk draws, the lanes of a track, a flywheel with the
/// heart rate over it, a boat, a pool from above, the stairs. It fills its frame and says nothing to VoiceOver.
struct CardioKit: View {
    enum Kind: Equatable {
        case route, track, wheel, boat, pool, stairs

        /// Nil for one that is best shown by the lifter doing it.
        init?(exerciseID: String) {
            switch exerciseID {
            case "walk", "hike", "outdoor-cycling": self = .route
            case "outdoor-run": self = .track
            case "spin-bike", "stationary-bike", "assault-bike": self = .wheel
            case "rowing-machine": self = .boat
            case "swimming": self = .pool
            case "stair-climber": self = .stairs
            default: return nil
            }
        }
    }

    let kind: Kind
    let light: TrailLight

    /// What every one of them is drawn at; the frame shows as much of it as fits.
    static let drawn = CGSize(width: 179, height: 104)

    var body: some View {
        ZStack {
            back
            Arriving { progress in
                Canvas { context, size in
                    var context = context
                    context.concatenate(Self.fit(size))
                    let done = min(1, max(0, progress))
                    switch kind {
                    case .route: RoutePainter(light: light, done: done).paint(in: context)
                    case .track: TrackLanesPainter(light: light, done: done).paint(in: context)
                    case .wheel: WheelPainter(light: light, done: done).paint(in: context)
                    case .boat: BoatPainter(light: light, done: done).paint(in: context)
                    case .pool: PoolLanesPainter(light: light, done: done).paint(in: context)
                    case .stairs: StairsPainter(light: light, done: done).paint(in: context)
                    }
                }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    @ViewBuilder private var back: some View {
        switch kind {
        case .boat, .pool: Color.clear
        case .route, .track: Landscape(light: light, stage: .init(foot: 44, up: 62, trailing: 34, radius: 22))
        case .wheel: Landscape(light: light, stage: .init(foot: 16, up: 66, trailing: 146, radius: 24))
        case .stairs: Landscape(light: light, stage: .init(foot: 10, up: 72, trailing: 128, radius: 22))
        }
    }

    /// Fills the frame, its foot and its middle kept.
    static func fit(_ size: CGSize) -> CGAffineTransform {
        let scale = max(size.width / drawn.width, size.height / drawn.height)
        return CGAffineTransform(
            a: scale, b: 0, c: 0, d: scale, tx: (size.width - drawn.width * scale) / 2,
            ty: size.height - drawn.height * scale)
    }

    /// Water in this light, near the top of the picture and at its foot.
    static func water(_ light: TrailLight) -> [Color] {
        let shade = light == .day ? 0 : light == .dusk ? 0.38 : 0.62
        return [0x5CBAD6, 0x167096].map { TrailLight.color($0).mix(with: light.line, by: shade) }
    }
}

/// A path over the hills, the part done in blue with where you are at its end.
private struct RoutePainter {
    let light: TrailLight
    let done: Double

    /// How much of the way is done at rest: there is always more to go.
    private static let rest = 0.62

    func paint(in context: GraphicsContext) {
        let hills = [
            ([CGPoint(x: 0, y: 66), CGPoint(x: 70, y: 56), CGPoint(x: 130, y: 58), CGPoint(x: 180, y: 64)], 0.32),
            ([CGPoint(x: 96, y: 106), CGPoint(x: 120, y: 82), CGPoint(x: 150, y: 73), CGPoint(x: 180, y: 70)], 0.12),
        ]
        for (points, lift) in hills {
            var hill = LandCurve.path(through: points)
            hill.addLine(to: CGPoint(x: 180, y: 106))
            hill.addLine(to: CGPoint(x: points[0].x, y: 106))
            hill.closeSubpath()
            context.fill(
                hill,
                with: LandPainter.down(
                    [light.ground.mix(with: light.rim, by: lift), light.ground], from: 54, to: 106))
        }
        var under = context
        under.translateBy(x: 0, y: 2)
        road(light.line.opacity(0.4), 1.12, to: 1, in: under)
        road(TrailLight.color(0xFFF3D0), 1, to: 1, in: context)
        let here = done * Self.rest
        road(Palette.accent, 0.5, to: here, in: context)
        let (tip, near) = (Self.point(here), CGFloat(1 - 0.45 * here))
        for (radius, color) in [(8, Color.white), (5.6, Palette.accent)] as [(CGFloat, Color)] {
            context.fill(Path(ellipseIn: CGRect(center: tip, radius: radius * near)), with: .color(color))
        }
    }

    private static func point(_ along: Double) -> CGPoint {
        CGPoint(
            x: 88 + sin(along * 7.4 + 0.5) * (46 - 32 * along) + along * 26, y: 106 - 46 * pow(along, 0.72))
    }

    private func road(_ color: Color, _ share: CGFloat, to end: Double, in context: GraphicsContext) {
        guard end > 0 else { return }
        let steps = (0...70).map { Double($0) / 70 * end }
        let edge = { (along: Double, side: CGFloat) -> CGPoint in
            let point = Self.point(along)
            return CGPoint(x: point.x + side * (13 - 9.4 * along) * share, y: point.y)
        }
        context.fill(
            LandPainter.shape(steps.map { edge($0, -1) } + steps.reversed().map { edge($0, 1) }), with: .color(color))
    }
}

/// A running track from the start line, one lane filling with blue.
private struct TrackLanesPainter {
    let light: TrailLight
    let done: Double

    private static let far = CGPoint(x: 122, y: 48)
    private static let foot: CGFloat = 104
    private static let top: CGFloat = 60

    /// Where a line that starts here at your feet is, this far up the picture.
    private static func across(_ start: CGFloat, at y: CGFloat) -> CGFloat {
        far.x + (start - far.x) * (y - far.y) / (foot - far.y)
    }

    func paint(in context: GraphicsContext) {
        let track = CGRect(x: 0, y: Self.top, width: 180, height: 46)
        let shade = light == .day ? 0 : light == .dusk ? 0.3 : 0.55
        context.fill(
            Path(track),
            with: LandPainter.down(
                [0xD9694C, 0xB23C26].map { TrailLight.color($0).mix(with: light.line, by: shade) }, from: Self.top,
                to: Self.foot))
        let lines: [CGFloat] = [-150, -76, -2, 72, 146, 220]
        let white = Color.white.opacity(0.88)
        for start in lines {
            context.fill(band(from: start - 1.7, to: start + 1.7, up: 1), with: .color(white))
        }
        for lane in 1..<lines.count - 1 {
            let middle = (lines[lane] + lines[lane + 1]) / 2
            var number = context
            number.translateBy(x: Self.across(middle, at: 95), y: 95)
            number.concatenate(CGAffineTransform(a: 1, b: 0, c: (Self.far.x - middle) / 90, d: 0.62, tx: 0, ty: 0))
            GearLetters(words: "\(lane)", size: 17, width: 40, ink: .white).paint(in: number)
        }
        // The lane that is yours.
        let mine = (lines[2] + lines[3]) / 2
        let up = CGFloat(done) * 0.62
        context.fill(band(from: mine - 9, to: mine + 9, up: up), with: .color(Palette.accent))
        let y = Self.foot - (Self.foot - Self.top) * up
        let tip = CGPoint(x: Self.across(mine, at: y), y: y)
        context.fill(Path(ellipseIn: CGRect(center: tip, radius: 7)), with: .color(.white))
        context.fill(Path(ellipseIn: CGRect(center: tip, radius: 4.9)), with: .color(Palette.accent))
    }

    private func band(from left: CGFloat, to right: CGFloat, up: CGFloat) -> Path {
        let y = Self.foot - (Self.foot - Self.top) * up
        return LandPainter.shape([
            CGPoint(x: left, y: Self.foot), CGPoint(x: Self.across(left, at: y), y: y),
            CGPoint(x: Self.across(right, at: y), y: y), CGPoint(x: right, y: Self.foot),
        ])
    }
}

#Preview {
    VStack {
        ForEach(TrailLight.allCases, id: \.self) { light in
            HStack {
                CardioKit(kind: .route, light: light)
                CardioKit(kind: .wheel, light: light)
            }
            HStack {
                CardioKit(kind: .track, light: light)
                CardioKit(kind: .boat, light: light)
            }
            HStack {
                CardioKit(kind: .pool, light: light)
                CardioKit(kind: .stairs, light: light)
            }
        }
    }
    .frame(height: 104 * 9 + 64)
}
