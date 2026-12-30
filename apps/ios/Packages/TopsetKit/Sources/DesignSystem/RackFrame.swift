import SwiftUI

/// Draws the steel of a gym's rack: two posts, and the shelves between them.
struct RackFrame {
    let width: CGFloat
    let height: CGFloat
    let light: TrailLight

    private static var margin: CGFloat { KettlebellRackShape.margin }

    /// What stands on it in someone's own colour. Black is lightened, or it is lost against the steel.
    static func fill(_ color: PlateColor) -> Color {
        color == .black ? TrailLight.color(0x4A5660) : color.fill
    }

    func posts(in context: GraphicsContext) {
        for x in [Self.margin, width - Self.margin] { post(at: x, in: context) }
    }

    private func post(at x: CGFloat, in context: GraphicsContext) {
        let ink = RackInks(light)
        let rect = CGRect(x: x - 5, y: 0, width: 10, height: height)
        let outline = Path(roundedRect: rect, cornerRadius: 3)
        context.fill(outline, with: .color(ink.kit))
        context.fill(
            Path(CGRect(x: x - 3.6, y: 3, width: 1.6, height: height - 6)),
            with: .color(ink.kit.mix(with: .white, by: 0.35)))
        for y in stride(from: 9, to: height - 4, by: 11) as StrideTo<CGFloat> {
            context.fill(
                Path(ellipseIn: CGRect(center: CGPoint(x: x + 0.6, y: y), radius: 1.5)),
                with: .color(ink.kit.mix(with: .white, by: 0.55)))
        }
        context.fill(
            Path(roundedRect: CGRect(x: x - 13, y: height - 3, width: 26, height: 6), cornerRadius: 3),
            with: .color(ink.kit))
    }

    /// A shelf whose things stand at `top`, with a front as tall as its words need.
    func shelf(at top: CGFloat, front: CGFloat = KettlebellRackShape.front, in context: GraphicsContext) {
        let kit = RackInks(light).kit
        let wide = width - Self.margin * 2
        context.fill(
            Path(
                roundedRect: CGRect(x: Self.margin - 3, y: top + 3, width: wide + 6, height: front), cornerRadius: 3),
            with: .color(kit))
        context.fill(
            Path(roundedRect: CGRect(x: Self.margin + 2, y: top - 1, width: wide - 4, height: 4), cornerRadius: 2),
            with: .color(kit.mix(with: .white, by: 0.45)))
    }
}
