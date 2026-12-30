import SwiftUI

/// Draws a rack of days: its steel, then what stands on each day, one after another.
struct DayRackPainter {
    let shape: DayRackShape
    let rack: DayRack
    let light: TrailLight
    let progress: Double

    func paint(in context: GraphicsContext) {
        let frame = RackFrame(width: shape.width, height: shape.height, light: light)
        frame.posts(in: context)
        frame.shelf(at: shape.beamTop, front: DayRackShape.beam, in: context)
        let scale = shape.scale(rack.item)
        for (index, shelf) in rack.shelves.enumerated() {
            let top = shape.top(index)
            frame.shelf(at: top, front: DayRackShape.front, in: context)
            let share = Turns.share(index, of: rack.shelves.count, at: progress)
            let inks = PlateSlab.Inks(RackFrame.fill(shelf.color))
            let days = shelf.trained.sorted()
            for (place, day) in days.enumerated() {
                let on = Turns.share(place, of: days.count, at: share)
                guard on > 0 else { continue }
                var placed = context
                placed.opacity = on
                placed.translateBy(x: shape.across(day), y: top - CGFloat(1 - on) * 14)
                placed.scaleBy(x: scale, y: scale)
                if rack.item == .kettlebell {
                    KettlebellMark(inks: inks, light: light).paint(in: placed)
                } else {
                    RackItemPainter(inks: inks, light: light).paint(rack.item, in: placed)
                }
            }
        }
    }
}
