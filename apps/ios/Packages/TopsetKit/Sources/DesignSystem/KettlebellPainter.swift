import SwiftUI

/// Draws a rack's posts and shelves with what stands on them, dropping on one after another.
struct KettlebellPainter {
    let shape: KettlebellRackShape
    let shelves: [KettlebellShelf]
    let light: TrailLight
    let progress: Double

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
                case .kettlebell: KettlebellMark(inks: inks, light: light).paint(in: placed)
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
}
