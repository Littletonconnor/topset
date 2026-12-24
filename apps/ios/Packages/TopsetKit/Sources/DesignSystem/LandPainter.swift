import SwiftUI

/// A mountain, as parts of the picture's width and height.
struct Peak {
    let x: CGFloat
    let y: CGFloat
    /// How far its two sides reach.
    let left: CGFloat
    let right: CGFloat

    init(_ x: CGFloat, _ y: CGFloat, _ left: CGFloat, _ right: CGFloat) {
        self.x = x
        self.y = y
        self.left = left
        self.right = right
    }
}

/// Mountains in one pair of inks, standing on one line.
struct MountainRange {
    let peaks: [Peak]
    let inks: LitInks
    /// Where their feet are, down the picture.
    let foot: CGFloat
    /// Which ridges they have; the same seed always draws the same ones.
    var seed = 5
}

/// Draws what every picture of the land is made of: a sky in flat bands, a
/// weight plate for its sun, and mountains with one side in the plate's light.
struct LandPainter {
    let size: CGSize
    let light: TrailLight
    /// The plate in the sky.
    let sun: CGRect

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
    func sky(depth: CGFloat? = nil, bands: [Color]? = nil, in context: GraphicsContext) {
        let height = depth ?? size.height
        let colors = bands ?? light.sky
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(colors[0]))
        for (band, top) in [0.22, 0.43, 0.6].enumerated() {
            let edge = Self.below(size) { x in
                height * (top + 0.02 * sin(x / max(size.width, 1) * 5 + CGFloat(band + 1) * 2))
            }
            context.fill(edge, with: .color(colors[band + 1]))
        }
        plate(in: context)
    }

    /// Rim, face, hub and bore, as on a bumper plate.
    private func plate(in context: GraphicsContext) {
        guard sun.width > 0 else { return }
        let inks = light.plate
        func disc(_ share: CGFloat) -> Path {
            let inset = sun.width / 2 * (1 - share)
            return Path(ellipseIn: sun.insetBy(dx: inset, dy: inset))
        }
        let radius = sun.width / 2
        context.fill(disc(1), with: .color(inks.rim))
        context.stroke(disc(0.86), with: .color(inks.face), lineWidth: radius * 0.035)
        context.fill(disc(0.72), with: .color(inks.face.opacity(0.55)))
        context.fill(disc(0.3), with: .color(inks.rim))
        context.stroke(disc(0.3), with: .color(inks.hub.opacity(0.7)), lineWidth: radius * 0.03)
        context.fill(disc(0.115), with: .color(inks.hub))
    }

    func mountains(_ range: MountainRange, in context: GraphicsContext) {
        // A tall, narrow picture keeps its mountains apart.
        let unit = size.height * min(max(size.width / max(size.height, 1) / 1.8, 0.6), 1)
        for (index, peak) in range.peaks.enumerated() {
            var rough = Rough(seed: range.seed + index * 13)
            let top = CGPoint(x: peak.x * size.width, y: peak.y * size.height)
            let height = range.foot - top.y
            guard height > 0 else { continue }
            let left = Self.side(from: top, across: -peak.left * unit, height: height, rough: &rough)
            let right = Self.side(from: top, across: peak.right * unit, height: height, rough: &rough)
            let fromLeft = sun.midX < top.x
            let spine = (1...6).map { step -> CGPoint in
                let down = CGFloat(step) / 6
                let jag: CGFloat = step.isMultiple(of: 2) ? -0.05 : 0.1
                let aside = height * (0.12 * down + jag * (1 - down * 0.2))
                return CGPoint(x: top.x + (fromLeft ? aside : -aside), y: top.y + height * down)
            }
            context.fill(Self.shape(left.reversed() + [top] + right), with: .color(range.inks.shade))
            context.fill(Self.shape([top] + (fromLeft ? left : right) + spine.reversed()), with: .color(range.inks.lit))
        }
    }

    /// A little print grain over the whole picture, so its flat inks look like a poster's.
    func grain(in context: GraphicsContext) {
        let paper = GraphicsContext.Shading.tiledImage(Image("grain", bundle: .module), scale: 1)
        context.fill(Path(CGRect(origin: .zero, size: size)), with: paper)
    }

    private static func side(from top: CGPoint, across: CGFloat, height: CGFloat, rough: inout Rough) -> [CGPoint] {
        (1...4).map { step in
            let down = CGFloat(step) / 4
            let bump = step < 4 ? (rough.next() - 0.5) * 0.1 : 0
            return CGPoint(x: top.x + across * down, y: top.y + height * (down + bump))
        }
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

/// Numbers from 0 to 1 that look random and are the same for the same seed.
struct Rough {
    private var state: UInt32

    init(seed: Int) { state = UInt32(truncatingIfNeeded: seed) }

    mutating func next() -> CGFloat {
        state = state &* 1_664_525 &+ 1_013_904_223
        return CGFloat(state) / CGFloat(UInt32.max)
    }
}
