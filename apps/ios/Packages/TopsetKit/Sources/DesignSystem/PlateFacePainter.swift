import SwiftUI

/// Draws a weight plate face on, lit from the top left, with its weight set at the top and the foot once there is room.
struct PlateFacePainter {
    let radius: CGFloat
    let inks: PlateSlab.Inks
    let hub: SteelInks
    var letters: String?
    var ink = Color.white

    /// A smaller plate has no room for its weight on it.
    static let lettered: CGFloat = 24

    func paint(at middle: CGPoint, in context: GraphicsContext) {
        var moved = context
        moved.translateBy(x: middle.x, y: middle.y)
        moved.fill(disc(1).offsetBy(dx: 1.5, dy: 2), with: .color(TrailLight.color(0x082234).opacity(0.45)))
        moved.fill(disc(1), with: across([inks.light, inks.face, inks.shade]))
        moved.stroke(disc(0.93), with: .color(.white.opacity(0.35)), lineWidth: 1.2)
        moved.stroke(disc(1), with: .color(TrailLight.color(0x082234).opacity(0.6)), lineWidth: 1)
        moved.fill(disc(0.5), with: across([inks.shade, inks.face, inks.face]))
        moved.stroke(disc(0.52), with: .color(.black.opacity(0.28)), lineWidth: 1.6)
        let hole = max(2.4, radius * 0.13)
        let steel = Path(ellipseIn: CGRect(center: .zero, radius: hole))
        moved.fill(steel, with: .color(hub.bright))
        moved.stroke(steel, with: .color(TrailLight.color(0x082234).opacity(0.6)), lineWidth: 0.8)
        guard let letters, radius > Self.lettered else { return }
        let text = Text(verbatim: letters).font(.system(size: max(9.5, radius * 0.3), weight: .heavy))
            .foregroundStyle(ink)
        moved.draw(text, at: CGPoint(x: 0, y: -radius * 0.71))
        moved.rotate(by: .degrees(180))
        moved.draw(text, at: CGPoint(x: 0, y: -radius * 0.71))
    }

    private func disc(_ share: CGFloat) -> Path { Path(ellipseIn: CGRect(center: .zero, radius: radius * share)) }

    private func across(_ colors: [Color]) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(colors: colors), startPoint: CGPoint(x: -radius * 0.7, y: -radius * 0.7),
            endPoint: CGPoint(x: radius * 0.7, y: radius * 0.7))
    }
}
