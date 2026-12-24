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
    /// How far the top row's faces are above the bottom row's; 0 for one row.
    var rise: CGFloat = 0

    /// The white ring round each face.
    static let ring: CGFloat = 3

    static func radius(face: CGFloat) -> CGFloat { face / 2 + ring }
    /// From the bottom of the faces to the point.
    static func tail(face: CGFloat) -> CGFloat { radius(face: face) * 0.42 }
    /// How tall a pin is for a face this size.
    static func height(face: CGFloat) -> CGFloat { radius(face: face) * 2 + tail(face: face) }

    /// All of it but the shade under its edge.
    var frame: CGRect {
        CGRect(
            x: first - radius, y: middle - rise - radius, width: last - first + radius * 2,
            height: tip.y - middle + rise + radius)
    }

    func moved(x: CGFloat, y: CGFloat) -> PinOutline {
        PinOutline(
            tip: CGPoint(x: tip.x + x, y: tip.y + y), first: first + x, last: last + x, radius: radius, rise: rise)
    }

    /// The bottom row's middle, down the picture.
    var middle: CGFloat { tip.y - radius * 1.42 }

    var path: Path {
        let (left, right) = (foot(towards: -1), foot(towards: 1))
        let aside = radius * Self.turn * 0.72
        return Path { path in
            path.move(to: tip)
            path.addCurve(
                to: left.point, control1: CGPoint(x: tip.x - radius * 0.1, y: tip.y),
                control2: CGPoint(x: max(left.point.x, tip.x - aside), y: left.point.y + radius * 0.05 * left.round))
            path.addArc(
                center: CGPoint(x: first, y: middle), radius: radius,
                startAngle: .radians(.pi / 2 + left.angle), endAngle: .degrees(180), clockwise: false)
            path.addArc(
                center: CGPoint(x: first, y: middle - rise), radius: radius, startAngle: .degrees(180),
                endAngle: .degrees(270), clockwise: false)
            path.addArc(
                center: CGPoint(x: last, y: middle - rise), radius: radius, startAngle: .degrees(270),
                endAngle: .degrees(360), clockwise: false)
            path.addArc(
                center: CGPoint(x: last, y: middle), radius: radius, startAngle: .degrees(0),
                endAngle: .radians(.pi / 2 - right.angle), clockwise: false)
            path.addLine(to: right.point)
            path.addCurve(
                to: tip,
                control1: CGPoint(x: min(right.point.x, tip.x + aside), y: right.point.y + radius * 0.05 * right.round),
                control2: CGPoint(x: tip.x + radius * 0.1, y: tip.y))
            path.closeSubpath()
        }
    }

    /// How far round its end a pin turns before its side leaves for the point.
    private static let turn: CGFloat = 0.42

    /// Where one side of the point meets the faces' outline: on the flat
    /// bottom between two faces, or round the end when the point is close to it.
    private func foot(towards side: CGFloat) -> (point: CGPoint, angle: CGFloat, round: CGFloat) {
        let reach = radius * 0.62
        let end = side < 0 ? first : last
        let beyond = (tip.x + side * reach - end) * side
        let round = min(max(beyond / reach, 0), 1.9)
        let angle = Self.turn * round
        let x = beyond > 0 ? end + side * radius * sin(angle) : tip.x + side * reach
        return (CGPoint(x: x, y: middle + radius * cos(angle)), angle, round)
    }

    /// White, a little darker on the side away from the plate, with a thin
    /// shade under its edge. Nothing falls on the land: the path slopes, so a
    /// flat shadow at the point hung over the sky.
    func paint(light: TrailLight, sunOnRight: Bool, in context: GraphicsContext) {
        let side: CGFloat = sunOnRight ? 1 : -1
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

    /// Round the outline, for the shade under it.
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
    /// How far the point is to the right of the face's middle, when the picture's edge keeps the face in.
    var lean: CGFloat = 0
    @ViewBuilder let face: Face

    /// Where the pin's middle goes for its point to touch `tip`.
    static func middle(tip: CGPoint, faceSize: CGFloat) -> CGPoint {
        CGPoint(x: tip.x, y: tip.y - PinOutline.height(face: faceSize) / 2)
    }

    /// How far across the face's middle goes so that the whole pin is in a picture this wide.
    static func across(_ tip: CGFloat, faceSize: CGFloat, width: CGFloat) -> CGFloat {
        let edge = PinOutline.radius(face: faceSize) + 3
        return max(edge, min(tip, width - edge))
    }

    var body: some View {
        let outline = PinOutline(
            tip: CGPoint(x: lean, y: 0), first: 0, last: 0, radius: PinOutline.radius(face: faceSize))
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
