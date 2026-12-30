import SwiftUI

/// Draws a rack's posts and shelves with what stands on them, dropping on one after another.
struct KettlebellPainter {
    let shape: KettlebellRackShape
    let shelves: [KettlebellShelf]
    let light: TrailLight
    let progress: Double

    func paint(in context: GraphicsContext) {
        let frame = RackFrame(width: shape.width, height: shape.height, light: light)
        frame.posts(in: context)
        for (index, shelf) in shelves.enumerated() {
            let top = shape.top(index)
            frame.shelf(at: top, in: context)
            let share = Turns.share(index, of: shelves.count, at: progress)
            let places = shape.bells(shelf.bells.count, of: shelf.item)
            for (place, isBest) in shelf.bells.enumerated() {
                let on = Turns.share(place, of: places.count, at: share)
                guard on > 0 else { continue }
                var placed = context
                placed.opacity = on
                placed.translateBy(x: places[place], y: top - CGFloat(1 - on) * 14)
                let color = RackFrame.fill(shelf.color)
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
}
