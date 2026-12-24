import CoreGraphics

/// Everyone on one level, sharing a pin that stands on its bar: side by side
/// up to five, in two rows past that. Every face is drawn, however many there are.
struct RackCrowd: Equatable, Identifiable {
    struct Face: Equatable, Identifiable {
        let id: String
        let middle: CGPoint
    }

    let level: Int
    let faceSize: CGFloat
    let faces: [Face]
    let outline: PinOutline

    var id: Int { level }

    /// The largest number of faces in one row.
    static let row = 5
    /// How far apart the bars are when two rows of faces fit between them.
    private static let roomy: CGFloat = 50
    /// Between two faces.
    private static let gap: CGFloat = 3

    /// A pin for each level someone is on.
    static func all(_ people: [LevelStander], bars: [RackBar], layout: RackLayout) -> [RackCrowd] {
        Dictionary(grouping: people.filter { bars.indices.contains($0.level) }, by: \.level)
            .map { level, standers in
                RackCrowd(
                    level: level, ids: standers.map(\.id),
                    tip: CGPoint(x: layout.middle, y: layout.rest(of: level, load: bars[level].load)), layout: layout)
            }
            .sorted { $0.level < $1.level }
    }

    private init(level: Int, ids: [String], tip: CGPoint, layout: RackLayout) {
        self.level = level
        // On a short phone the bars are too close for a second row.
        let rows = ids.count > Self.row && layout.step >= Self.roomy ? 2 : 1
        let across = (ids.count + rows - 1) / rows
        // In front of the uprights, clear of the plates.
        let width = (layout.half + RackLayout.collar) * 2
        let size = Self.size(ids.count, across: across, width: width, step: layout.step)
        let radius = PinOutline.radius(face: size)
        let rise = rows == 1 ? 0 : size + Self.gap
        // Too many to fit side by side overlap, so nobody is left out.
        let apart = across > 1 ? min(size + Self.gap, (width - radius * 2) / CGFloat(across - 1)) : 0
        let reach = apart * CGFloat(across - 1) / 2
        outline = PinOutline(tip: tip, first: tip.x - reach, last: tip.x + reach, radius: radius, rise: rise)
        let middle = outline.middle
        faceSize = size
        faces = ids.enumerated().map { index, id in
            let isTop = rows == 2 && index < across
            let place = isTop || rows == 1 ? index : index - across
            // A shorter bottom row is in the middle of the pin.
            let inRow = isTop || rows == 1 ? min(across, ids.count) : ids.count - across
            let start = tip.x - apart * CGFloat(inRow - 1) / 2
            return Face(
                id: id, middle: CGPoint(x: start + apart * CGFloat(place), y: middle - (isTop ? rise : 0)))
        }
    }

    /// As large as the room above the bar and beside the plates allows.
    private static func size(_ count: Int, across: Int, width: CGFloat, step: CGFloat) -> CGFloat {
        let wish: CGFloat = [39, 35, 31, 28][min(count, 4) - 1]
        let fit = (width - PinOutline.ring * 2 + gap) / CGFloat(across) - gap
        // One pin is no taller than the space up to the next bar.
        let tall =
            across == count
            ? step * 0.8 / 1.21 - PinOutline.ring * 2 : (step * 0.94 - gap - PinOutline.ring * 2.42) / 2.21
        return max(16, min(wish, fit, tall))
    }
}
