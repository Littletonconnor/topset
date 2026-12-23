import CoreGraphics

/// Where everything on a loaded bar goes. Lengths along the bar are real
/// millimetres from the sleeve's collar outward, turned into points by one
/// angle of view, the one the plate and bar pictures were taken from.
struct BarLayout: Equatable {
    /// The plate thicknesses there is a picture of, in millimetres.
    static let thicknesses = [14, 18, 23, 29, 38, 50, 66, 95]
    /// How much of the sleeve holds plates, after room for the clip.
    static let room: CGFloat = 369
    /// More plates than this would not fit, so a bigger group's plates each stand for more than one workout.
    static let mostPlates = 26
    /// The pictures' own scale.
    static let pixelsPerMillimetre: CGFloat = 1.7
    /// The sleeve's outer end.
    static let sleeveEnd: CGFloat = 418

    let size: CGSize
    /// Where the sleeve's outer end starts, from the leading edge.
    let leading: CGFloat
    /// Workouts the bar has room for: its plates get thicker as this gets smaller.
    let slots: Int

    /// Points in a millimetre: a stack of plates and its shadow fill the height.
    var scale: CGFloat { size.height / 505 }

    /// The thickest plate that still leaves room for every workout.
    var thickness: Int { Self.thickness(slots: slots) }

    static func thickness(slots: Int) -> Int {
        let share = room / CGFloat(max(slots, 1))
        return thicknesses.last { CGFloat($0) <= share } ?? thicknesses[0]
    }

    /// The point `millimetres` out along the middle of the bar.
    func point(_ millimetres: CGFloat) -> CGPoint {
        let innerX = leading + Self.sleeveEnd * 0.866 * scale
        let innerY = size.height / 2 - 20 * scale
        return CGPoint(x: innerX - millimetres * 0.866 * scale, y: innerY + millimetres * 0.0868 * scale)
    }

    /// The middle of the plate in this place, 0 against the collar.
    func middle(of place: Int) -> CGFloat { 1 + (CGFloat(place) + 0.5) * CGFloat(thickness) }

    /// The outside face of `count` plates.
    func face(of count: Int) -> CGFloat { 1 + CGFloat(count * thickness) }

    /// Turns a drawing on a plate's outside face, in millimetres from its
    /// middle, into the same drawing seen from the side.
    func faceTransform(at millimetres: CGFloat) -> CGAffineTransform {
        let middle = point(millimetres)
        return CGAffineTransform(
            a: 0.5 * scale, b: 0.15 * scale, c: 0, d: 0.985 * scale, tx: middle.x, ty: middle.y)
    }

    /// How many plates to draw for `done` of `planned` workouts. A big
    /// group's bar is full only once every workout is done.
    static func drawn(done: Int, planned: Int) -> Int {
        guard planned > mostPlates else { return min(done, mostPlates) }
        guard done < planned else { return mostPlates }
        return min(mostPlates - 1, done * mostPlates / planned)
    }
}
