import SwiftUI

/// Draws what every picture of the land is made of: a sky in soft bands, a
/// weight plate for its sun, mountains with one side in the plate's light, and
/// the haze and the light between them.
struct LandPainter {
    let size: CGSize
    let light: TrailLight
    /// The plate in the sky.
    let sun: CGRect
    /// The plate's inks, when they aren't the hour's own.
    var plate: PlateInks?

    static let far = [Peak(0.02, 0.5, 0.4, 0.5), Peak(0.3, 0.66, 0.4, 0.4), Peak(0.98, 0.46, 0.5, 0.5)]
    /// The far mountains with the left one no taller than the hills in front, for words over the sky on that side.
    static let farUnderWords = [Peak(0.02, 0.72, 0.4, 0.5)] + far.dropFirst()
    static let near = [Peak(0.14, 0.7, 0.45, 0.5), Peak(0.46, 0.78, 0.4, 0.45), Peak(0.88, 0.7, 0.45, 0.5)]
    /// Both ranges on a widget, where words fill the leading side almost to the ground.
    static let farLow = [Peak(0.02, 0.8, 0.3, 0.4), Peak(0.3, 0.76, 0.3, 0.35), Peak(0.98, 0.46, 0.5, 0.5)]
    static let nearLow = [Peak(0.14, 0.81, 0.28, 0.32), Peak(0.46, 0.79, 0.36, 0.4), Peak(0.88, 0.7, 0.45, 0.5)]
    /// Both ranges on the Lock Screen, where words fill the leading side down to the ground: hills only past the words.
    static let farPastWords = [Peak(0.68, 0.7, 0.25, 0.4), Peak(0.98, 0.46, 0.4, 0.5)]
    static let nearPastWords = [Peak(0.62, 0.79, 0.2, 0.36), Peak(0.88, 0.7, 0.45, 0.5)]
    /// How far down words may reach over the low hills.
    static let lowSky = 0.76

    /// - Parameters:
    ///   - depth: how far down the sky goes, when land covers the rest.
    ///   - bands: its four colours, when they aren't the hour's own.
    ///   - hasWords: words stand on the leading side, so it stays dark enough for them.
    func sky(
        depth: CGFloat? = nil, bands: [Color]? = nil, hasWords: Bool = false, in context: GraphicsContext
    ) {
        let height = depth ?? size.height
        let colors = bands ?? light.sky
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(colors[0]))
        for (band, top) in [0.22, 0.43, 0.6].enumerated() {
            let edge = Self.below(size) { x in
                height * (top + 0.02 * sin(x / max(size.width, 1) * 5 + CGFloat(band + 1) * 2))
            }
            let upper = colors[band].mix(with: colors[band + 1], by: 0.62)
            context.fill(edge, with: self.band(from: height * top, in: upper, colors[band + 1]))
        }
        if hasWords, light == .dusk { dusk(in: context) }
        SunPlate(frame: sun, inks: plate ?? light.plate, line: light.line).paint(in: context)
    }

    /// How much of the evening's darkest colour is over the sky behind words: white reads at 4.5:1 even on its orange.
    static let duskShade = 0.45

    /// The side of an evening sky away from the plate is already darker, back to clear behind the plate.
    private func dusk(in context: GraphicsContext) {
        let dark = light.sky[0]
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(colors: [dark.opacity(Self.duskShade), dark.opacity(0)]),
                startPoint: CGPoint(x: sun.minX, y: 0), endPoint: CGPoint(x: sun.maxX, y: 0)))
    }

    /// A band of sky is a little darker along its top, so it has depth and no hard step.
    private func band(from top: CGFloat, in upper: Color, _ lower: Color) -> GraphicsContext.Shading {
        Self.down([upper, lower], from: top, to: top + size.height * 0.16)
    }

    func mountains(_ range: MountainRange, in context: GraphicsContext) {
        // A tall, narrow picture keeps its mountains apart.
        let unit = size.height * min(max(size.width / max(size.height, 1) / 1.8, 0.6), 1)
        for peak in range.peaks {
            LitMountain(
                top: CGPoint(x: peak.x * size.width, y: peak.y * size.height), foot: range.foot,
                left: peak.left * unit, right: peak.right * unit, inks: range.inks, light: light, sun: sun.midX
            )
            .paint(in: context)
        }
    }

    /// Air at the foot of the mountains, thicker the lower it is.
    func haze(foot: CGFloat, height: CGFloat, opacity: Double, in context: GraphicsContext) {
        context.fill(
            Path(CGRect(x: 0, y: foot - height, width: size.width, height: height)),
            with: Self.down([light.haze.opacity(0), light.haze.opacity(opacity)], from: foot - height, to: foot))
    }

    /// The plate's light on whatever `context` is clipped to.
    func sunlight(_ glow: Glow, in context: GraphicsContext) {
        let (center, radius, opacity) = (glow.center, glow.radius, glow.opacity)
        var lit = context
        lit.translateBy(x: center.x, y: center.y)
        lit.scaleBy(x: 1, y: glow.flat)
        let color = light.plate.face
        lit.fill(
            Path(ellipseIn: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)),
            with: .radialGradient(
                Gradient(stops: [
                    .init(color: color.opacity(opacity), location: 0),
                    .init(color: color.opacity(opacity * 0.35), location: 0.55),
                    .init(color: color.opacity(0), location: 1),
                ]), center: .zero, startRadius: 0, endRadius: radius))
    }

    /// A pool of light, strongest in its middle.
    struct Glow {
        let center: CGPoint
        let radius: CGFloat
        let opacity: Double
        /// How much shorter than wide it is, for light on level ground.
        var flat: CGFloat = 1
    }

    /// Level ground under `line`, darker toward your feet, with the light along its top.
    func ground(under line: (CGFloat) -> CGFloat, from top: CGFloat, in context: GraphicsContext) {
        context.fill(
            Self.below(size, line), with: Self.down([light.ground, light.deepGround], from: top, to: size.height))
        context.stroke(
            Self.along(from: -4, to: size.width + 4, line), with: .color(light.edge), lineWidth: 1.3)
    }

    /// A little print grain over the whole picture, so its flat inks look like a poster's.
    func grain(in context: GraphicsContext) {
        let paper = GraphicsContext.Shading.tiledImage(Image("grain", bundle: .module), scale: 1)
        context.fill(Path(CGRect(origin: .zero, size: size)), with: paper)
    }

    static func down(_ colors: [Color], from top: CGFloat, to bottom: CGFloat) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(colors: colors), startPoint: CGPoint(x: 0, y: top), endPoint: CGPoint(x: 0, y: bottom))
    }

    static func shape(_ points: [CGPoint]) -> Path {
        Path { path in
            path.addLines(points)
            path.closeSubpath()
        }
    }

    /// Everything under a line across the picture.
    static func below(_ size: CGSize, _ line: (CGFloat) -> CGFloat) -> Path {
        shape(
            stride(from: -4, through: size.width + 8, by: 5).map { CGPoint(x: $0, y: line($0)) } + [
                CGPoint(x: size.width + 8, y: size.height + 4), CGPoint(x: -4, y: size.height + 4),
            ])
    }

    /// A line across the picture, between two places along it.
    static func along(from start: CGFloat, to end: CGFloat, _ line: (CGFloat) -> CGFloat) -> Path {
        Path { path in
            path.addLines(
                stride(from: start, to: end, by: 4).map { CGPoint(x: $0, y: line($0)) } + [
                    CGPoint(x: end, y: line(end))
                ])
        }
    }
}
