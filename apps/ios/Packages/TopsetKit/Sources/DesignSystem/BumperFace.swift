import SwiftUI

/// Draws a bumper plate from the front: its rubber lit from the upper left,
/// the weight cast on it twice, a raised ring and a steel hub.
struct BumperFace {
    let color: Color
    /// "45"; nil for a plain one.
    var letters: String?
    /// Cast small, around the hub, which leaves the rim clear.
    var isLetteredInside = false
    var ink: Color = .white
    let light: TrailLight

    func paint(at middle: CGPoint, radius: CGFloat, in context: GraphicsContext) {
        func disc(_ share: CGFloat) -> Path {
            Path(ellipseIn: CGRect(center: middle, radius: radius * share))
        }
        let across = radius * 0.7
        func lit(_ colors: [Color]) -> GraphicsContext.Shading {
            .linearGradient(
                Gradient(colors: colors), startPoint: CGPoint(x: middle.x - across, y: middle.y - across),
                endPoint: CGPoint(x: middle.x + across, y: middle.y + across))
        }
        context.fill(disc(1.04), with: .color(light.line.opacity(0.8)))
        context.fill(disc(1), with: lit([color.mix(with: .white, by: 0.5), color, color.mix(with: .black, by: 0.25)]))
        context.fill(disc(0.93), with: lit([color.mix(with: .white, by: 0.12), color.mix(with: .black, by: 0.06)]))
        context.stroke(disc(0.6), with: .color(.black.opacity(0.28)), lineWidth: radius * 0.035)
        context.stroke(disc(0.565), with: .color(.white.opacity(0.4)), lineWidth: radius * 0.02)
        if let letters {
            for turn in [0.0, 180] {
                var cast = context
                cast.translateBy(x: middle.x, y: middle.y)
                cast.rotate(by: .degrees(turn))
                cast.translateBy(x: 0, y: -radius * (isLetteredInside ? 0.435 : 0.76))
                let size = radius * (isLetteredInside ? 0.18 : 0.28)
                GearLetters(words: letters, size: size, width: radius * 0.7, ink: ink).paint(in: cast)
            }
        }
        let steel = light.steel
        context.fill(disc(0.3), with: lit([.white, steel.bright, steel.face]))
        context.fill(disc(0.17), with: .color(light.line))
    }
}
