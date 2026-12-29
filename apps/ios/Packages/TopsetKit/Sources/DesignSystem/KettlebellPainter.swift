import SwiftUI

/// Draws a rack's posts and shelves with what stands on them, dropping on one after another.
struct KettlebellPainter {
    let shape: KettlebellRackShape
    let shelves: [KettlebellShelf]
    let light: TrailLight
    let progress: Double

    private static let edge = GraphicsContext.Shading.color(TrailLight.color(0x061A26).opacity(0.75))

    func paint(in context: GraphicsContext) {
        for x in [KettlebellRackShape.margin, shape.width - KettlebellRackShape.margin] { post(at: x, in: context) }
        for (index, shelf) in shelves.enumerated() {
            let top = shape.top(index)
            self.shelf(at: top, in: context)
            let share = Turns.share(index, of: shelves.count, at: progress)
            let places = shape.bells(shelf.bells.count, of: shelf.item)
            for (place, isBest) in shelf.bells.enumerated() {
                let on = Turns.share(place, of: places.count, at: share)
                guard on > 0 else { continue }
                var placed = context
                placed.opacity = on
                placed.translateBy(x: places[place], y: top - CGFloat(1 - on) * 14)
                let color = shelf.color == .black ? TrailLight.color(0x4A5660) : shelf.color.fill
                let inks = isBest ? PlateSlab.Inks.gold : .init(color)
                switch shelf.item {
                case .kettlebell: bell(inks, in: placed)
                case .plate:
                    let size = shelf.sizes.indices.contains(place) ? shelf.sizes[place] : 1
                    let radius = (shape.apart(shelf.bells.count, of: .plate) / 2 - 0.6) * size
                    // Standing on the shelf, whatever its size.
                    BumperFace(color: isBest ? Palette.recordShape : color, light: light)
                        .paint(at: CGPoint(x: 0, y: -radius * 1.04), radius: radius, in: placed)
                default: RackItemPainter(inks: inks, light: light).paint(shelf.item, in: placed)
                }
            }
        }
    }

    private func post(at x: CGFloat, in context: GraphicsContext) {
        let ink = RackInks(light)
        let rect = CGRect(x: x - 5, y: 0, width: 10, height: shape.height)
        let outline = Path(roundedRect: rect, cornerRadius: 3)
        context.fill(outline, with: .color(ink.kit))
        context.fill(
            Path(CGRect(x: x - 3.6, y: 3, width: 1.6, height: shape.height - 6)),
            with: .color(ink.kit.mix(with: .white, by: 0.35)))
        for y in stride(from: 9, to: shape.height - 4, by: 11) as StrideTo<CGFloat> {
            context.fill(
                Path(ellipseIn: CGRect(center: CGPoint(x: x + 0.6, y: y), radius: 1.5)),
                with: .color(ink.kit.mix(with: .white, by: 0.55)))
        }
        context.fill(
            Path(roundedRect: CGRect(x: x - 13, y: shape.height - 3, width: 26, height: 6), cornerRadius: 3),
            with: .color(ink.kit))
    }

    private func shelf(at top: CGFloat, in context: GraphicsContext) {
        let kit = RackInks(light).kit
        let left = KettlebellRackShape.margin
        let wide = shape.width - left * 2
        let front = CGRect(x: left - 3, y: top + 3, width: wide + 6, height: KettlebellRackShape.front)
        context.fill(Path(roundedRect: front, cornerRadius: 3), with: .color(kit))
        context.fill(
            Path(roundedRect: CGRect(x: left + 2, y: top - 1, width: wide - 4, height: 4), cornerRadius: 2),
            with: .color(kit.mix(with: .white, by: 0.45)))
    }

    /// A kettlebell standing at the start of `context`.
    private func bell(_ inks: PlateSlab.Inks, in context: GraphicsContext) {
        let handle = Path { path in
            path.move(to: CGPoint(x: -6.2, y: -15))
            path.addCurve(
                to: CGPoint(x: -3.6, y: -30), control1: CGPoint(x: -9.5, y: -24), control2: CGPoint(x: -7.5, y: -30))
            path.addLine(to: CGPoint(x: 3.6, y: -30))
            path.addCurve(
                to: CGPoint(x: 6.2, y: -15), control1: CGPoint(x: 7.5, y: -30), control2: CGPoint(x: 9.5, y: -24))
        }
        let round = { (width: CGFloat) in StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round) }
        context.stroke(handle, with: Self.edge, style: round(5))
        let steel = light.steel
        context.stroke(
            handle, with: across([steel.bright, steel.face, steel.dark], from: -8, to: 8), style: round(3.4))
        let body = Path { path in
            path.move(to: CGPoint(x: -6, y: 0))
            path.addCurve(
                to: CGPoint(x: 0, y: -19.4), control1: CGPoint(x: -14, y: -4), control2: CGPoint(x: -13.5, y: -19))
            path.addCurve(to: CGPoint(x: 6, y: 0), control1: CGPoint(x: 13.5, y: -19), control2: CGPoint(x: 14, y: -4))
            path.closeSubpath()
        }
        context.fill(body, with: across([inks.light, inks.face, inks.shade], from: -10, to: 10))
        context.stroke(body, with: Self.edge, lineWidth: 1.1)
        let middle = CGPoint(x: 0, y: -9.2)
        context.fill(Path(ellipseIn: CGRect(center: middle, radius: 4.3)), with: .color(.white.opacity(0.92)))
        context.fill(Path(ellipseIn: CGRect(center: middle, radius: 2.2)), with: .color(inks.face))
        let shine = Path { path in
            path.addArc(
                center: CGPoint(x: -1, y: -9.5), radius: 8.4, startAngle: .degrees(194), endAngle: .degrees(256),
                clockwise: false)
        }
        context.stroke(shine, with: .color(.white.opacity(0.6)), style: round(1.6))
    }

    private func across(_ colors: [Color], from left: CGFloat, to right: CGFloat) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(colors: colors), startPoint: CGPoint(x: left, y: -10), endPoint: CGPoint(x: right, y: -4))
    }
}
