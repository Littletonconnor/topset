import SwiftUI

/// A pool's lane from the end of it: the line on the bottom and a rope of floats each side.
struct PoolLanesPainter {
    let light: TrailLight
    let done: Double

    private static let far = CGPoint(x: 100, y: -34)

    /// Where a line this far to the side of the lane is, this far down the picture.
    private static func across(_ side: CGFloat, at y: CGFloat) -> CGFloat { far.x + side * (y - far.y) / 138 }

    func paint(in context: GraphicsContext) {
        let size = CardioKit.drawn
        let shade = light == .day ? 0 : light == .dusk ? 0.38 : 0.62
        let water = [0x8FE0E4, 0x22A3B4].map { TrailLight.color($0).mix(with: light.line, by: shade) }
        context.fill(
            Path(CGRect(x: -40, y: -40, width: size.width + 80, height: size.height + 80)),
            with: LandPainter.down(water, from: 0, to: size.height))
        // Light from the windows on the bottom.
        for (left, right) in [(-120, -70), (60, 130)] as [(CGFloat, CGFloat)] {
            context.fill(strip(from: left, to: right, top: -40), with: .color(.white.opacity(0.2)))
        }
        let line = TrailLight.color(0x0B5F78).mix(with: light.line, by: shade)
        context.fill(strip(from: -6, to: 6, top: 12), with: .color(line))
        context.fill(Path(CGRect(x: Self.far.x - 5, y: 9, width: 10, height: 4)), with: .color(line))
        for row in 0..<6 {
            let down = 14 + CGFloat(row * row) * 2.8 + CGFloat(row) * 4
            let wave = LandPainter.along(from: 0, to: size.width) { x in
                down + 1.4 * sin(x * 0.08 + CGFloat(row) * 2 + CGFloat(done) * 2)
            }
            context.stroke(wave, with: .color(.white.opacity(0.32)), lineWidth: 0.8 + CGFloat(row) * 0.2)
        }
        for side in [-62, 58] as [CGFloat] { rope(side, in: context) }
    }

    private func strip(from left: CGFloat, to right: CGFloat, top: CGFloat) -> Path {
        LandPainter.shape([
            CGPoint(x: Self.across(left, at: top), y: top), CGPoint(x: Self.across(right, at: top), y: top),
            CGPoint(x: Self.across(right, at: 108), y: 108), CGPoint(x: Self.across(left, at: 108), y: 108),
        ])
    }

    /// Floats that bob as the water settles.
    private func rope(_ side: CGFloat, in context: GraphicsContext) {
        for float in 0..<15 {
            let y = 3 + pow(CGFloat(float) / 14, 1.45) * 105
            let near = (y - Self.far.y) / 138
            let bob = sin(CGFloat(float) * 0.8 + CGFloat(1 - done) * 5) * 0.9 * near
            let ball = CGRect(center: CGPoint(x: Self.across(side, at: y) + bob, y: y), radius: 4.6 * near)
            context.fill(Path(ellipseIn: ball.offsetBy(dx: 1, dy: 1.6)), with: .color(light.line.opacity(0.35)))
            let inks = float % 4 < 2 ? [0x5CB0FF, 0x0A6CF0] : [0xFFFFFF, 0xC9DDE2]
            context.fill(
                Path(ellipseIn: ball),
                with: LandPainter.down(inks.map(TrailLight.color), from: ball.minY, to: ball.maxY))
        }
    }
}
