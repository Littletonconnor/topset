import SwiftUI

/// Stairs lit one after another as they are climbed.
struct StairsPainter {
    let light: TrailLight
    let done: Double

    private static let count = 7
    /// How many are climbed at rest: there is always more to go.
    private static let climbed = 5

    func paint(in context: GraphicsContext) {
        let (wide, tall) = (CGFloat(27), CGFloat(12))
        for step in 0..<Self.count {
            let block = CGRect(
                x: CGFloat(step) * wide - 4, y: CardioKit.drawn.height - CGFloat(step + 1) * tall, width: wide + 200,
                height: 140)
            context.fill(
                Path(roundedRect: block, cornerRadius: 1.5),
                with: .color(light.ground.mix(with: .white, by: step.isMultiple(of: 2) ? 0.09 : 0.03)))
            context.fill(
                Path(CGRect(x: block.minX, y: block.minY, width: wide, height: 140)),
                with: .linearGradient(
                    Gradient(colors: [.white.opacity(0.12), .black.opacity(0.14)]),
                    startPoint: CGPoint(x: block.minX, y: 0), endPoint: CGPoint(x: block.minX + wide, y: 0)))
            let isOn = step < Self.climbed && Turns.share(step, of: Self.climbed, at: done) > 0.5
            let tread = CGRect(x: block.minX - 1.5, y: block.minY, width: wide + 2, height: 3.8)
            context.fill(
                Path(roundedRect: tread, cornerRadius: 1.6), with: .color(isOn ? Palette.accent : light.steel.face))
            context.fill(
                Path(CGRect(x: block.minX, y: block.minY + 0.5, width: wide - 1, height: 0.9)),
                with: .color(.white.opacity(0.6)))
        }
    }
}
