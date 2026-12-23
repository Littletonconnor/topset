import SwiftUI

/// The outline of a pin: round where the faces are, running smoothly to one
/// point on the path. Several people share one pin, side by side.
struct PinOutline: Equatable {
    /// Where it touches the path.
    let tip: CGPoint
    /// The first and the last face's middle, across.
    let first: CGFloat
    let last: CGFloat
    /// Of its round ends: half a face and its ring.
    let radius: CGFloat

    /// The white ring round each face.
    static let ring: CGFloat = 3

    static func radius(face: CGFloat) -> CGFloat { face / 2 + ring }
    /// From the bottom of the faces to the point.
    static func tail(face: CGFloat) -> CGFloat { radius(face: face) * 0.42 }
    /// How tall a pin is for a face this size.
    static func height(face: CGFloat) -> CGFloat { radius(face: face) * 2 + tail(face: face) }

    /// Everything of it but its shadow.
    var frame: CGRect {
        CGRect(x: first - radius, y: middle - radius, width: last - first + radius * 2, height: tip.y - middle + radius)
    }

    func moved(x: CGFloat, y: CGFloat) -> PinOutline {
        PinOutline(tip: CGPoint(x: tip.x + x, y: tip.y + y), first: first + x, last: last + x, radius: radius)
    }

    /// The faces' middle, down the picture.
    var middle: CGFloat { tip.y - radius * 1.42 }

    var path: Path {
        let shared = last - first > 0.5
        // Where the round end turns into the tail.
        let turn: CGFloat = 0.42
        let aside = radius * sin(turn)
        let bottom = shared ? middle + radius : middle + radius * cos(turn)
        let left = CGPoint(x: shared ? first : first - aside, y: bottom)
        let right = CGPoint(x: shared ? last : last + aside, y: bottom)
        let neck = middle + radius * 1.55
        let hip = middle + radius * (cos(turn) + 0.05)
        return Path { path in
            path.move(to: tip)
            path.addCurve(
                to: left, control1: CGPoint(x: tip.x - radius * 0.1, y: neck),
                control2: CGPoint(x: max(left.x, tip.x - aside * 0.75), y: hip))
            let start = Angle.radians(.pi / 2 + (shared ? 0 : turn))
            path.addArc(
                center: CGPoint(x: first, y: middle), radius: radius, startAngle: start, endAngle: .degrees(270),
                clockwise: false)
            path.addArc(
                center: CGPoint(x: last, y: middle), radius: radius, startAngle: .degrees(270),
                endAngle: .degrees(360) + .radians(.pi / 2 - (shared ? 0 : turn)), clockwise: false)
            path.addCurve(
                to: tip, control1: CGPoint(x: min(right.x, tip.x + aside * 0.75), y: hip),
                control2: CGPoint(x: tip.x + radius * 0.1, y: neck))
            path.closeSubpath()
        }
    }

    /// White, a little darker on the side away from the plate, with its shadow
    /// where it lands.
    func paint(light: TrailLight, sunOnRight: Bool, in context: GraphicsContext) {
        let side: CGFloat = sunOnRight ? 1 : -1
        let cast = CGRect(
            x: tip.x - radius * 0.52 - side * radius * 0.18, y: tip.y - radius * 0.1, width: radius * 1.04,
            height: radius * 0.26)
        context.fill(Path(ellipseIn: cast), with: .color(light.shadow.opacity(0.45)))
        context.fill(path.offsetBy(dx: 0, dy: 1.6), with: .color(light.shadow.opacity(0.3)))
        context.fill(path, with: .color(.white))
        var shaded = context
        shaded.clip(to: path)
        shaded.clip(
            to: path.offsetBy(dx: side * Self.ring * 0.7, dy: -Self.ring * 0.7), options: .inverse)
        shaded.fill(path, with: .color(.white.mix(with: light.near.shade, by: 0.3)))
    }
}

/// An empty pin. It is as large as its outline and is moved into place, so it
/// slides along with its faces.
struct PinBody: View {
    let outline: PinOutline
    let light: TrailLight
    let sunOnRight: Bool

    /// Round the outline, for its shadow.
    private static let room: CGFloat = 6

    var body: some View {
        let frame = outline.frame
        Canvas { context, _ in
            outline.moved(x: Self.room - frame.minX, y: Self.room - frame.minY)
                .paint(light: light, sunOnRight: sunOnRight, in: context)
        }
        .padding(-Self.room)
        .frame(width: frame.width, height: frame.height)
    }
}

/// One face in a pin of its own.
struct TrailPin<Face: View>: View {
    let light: TrailLight
    /// The size `face` draws itself.
    let faceSize: CGFloat
    /// The lifter's own pin has a blue ring.
    var mine = false
    var sunOnRight = true
    @ViewBuilder let face: Face

    /// Where the pin's middle goes for its point to touch `tip`.
    static func middle(tip: CGPoint, faceSize: CGFloat) -> CGPoint {
        CGPoint(x: tip.x, y: tip.y - PinOutline.height(face: faceSize) / 2)
    }

    var body: some View {
        let outline = PinOutline(tip: .zero, first: 0, last: 0, radius: PinOutline.radius(face: faceSize))
        PinBody(outline: outline, light: light, sunOnRight: sunOnRight)
            .overlay(alignment: .top) { face.pinRing(mine: mine).fixedSize().padding(.top, PinOutline.ring) }
    }
}

extension CGRect {
    var center: CGPoint { CGPoint(x: midX, y: midY) }
}

extension View {
    /// The ring round a face in a pin: blue inside the white round the lifter's own.
    func pinRing(mine: Bool) -> some View {
        overlay { if mine { Circle().strokeBorder(Palette.accent, lineWidth: 3) } }
    }
}
