import SwiftUI

/// Draws the bar and the bodies of the two people under it. Their faces are
/// views of their own, laid over this.
struct PartnerLiftPainter {
    let shape: PartnerLiftShape
    let light: TrailLight
    /// Nil is the open place: a white outline of a person, and plates still to bring.
    let friend: PlateColor?

    private var unit: CGFloat { shape.unit }
    private var ink: Color { Color(light.lifter.body) }

    func paint(in context: GraphicsContext) {
        body(.me, color: PlateColor.blue.fill, in: context)
        if let friend {
            body(.friend, color: friend.fill, in: context)
        } else {
            outline(in: context)
        }
        bar(in: context)
        fists(.me, fill: ink, edge: light.rim, in: context)
        let isOpen = friend == nil
        fists(.friend, fill: isOpen ? .white : ink, edge: isOpen ? Palette.accent : light.rim, in: context)
    }

    /// Dark against the plate with a bright edge, in a shirt of their own colour.
    private func body(_ side: PartnerSide, color: Color, in context: GraphicsContext) {
        let lifter = shape.lifter(side)
        figure(lifter, color: light.rim, grown: 2.2, in: context)
        figure(lifter, color: ink, in: context)
        torso(lifter, color: color, in: context)
        shorts(lifter, in: context)
        shoes(lifter, color: .white, in: context)
    }

    /// The place kept for whoever is next.
    private func outline(in context: GraphicsContext) {
        let lifter = shape.lifter(.friend)
        var faint = context
        faint.opacity = 0.88
        faint.drawLayer { layer in
            figure(lifter, color: Palette.accent, grown: 2.4, in: layer)
            figure(lifter, color: .white, in: layer)
        }
    }

    private static let sides: [CGFloat] = [-1, 1]

    /// The whole person in one color, `grown` wider all round for an edge.
    private func figure(
        _ lifter: PartnerLiftShape.Lifter, color: Color, grown: CGFloat = 0, in context: GraphicsContext
    ) {
        for (side, hand) in zip(Self.sides, lifter.hands) {
            let arm = Path { path in
                path.move(to: CGPoint(x: lifter.x + side * 11.5 * unit, y: lifter.shoulder + 3 * unit))
                path.addQuadCurve(
                    to: hand,
                    control: CGPoint(
                        x: lifter.x + side * (shape.faceSize / 2 + 11.5 * unit),
                        y: (hand.y + lifter.shoulder) / 2 + 9 * unit))
            }
            context.stroke(arm, with: .color(color), style: rounded(7.4 + grown))
            let leg = Path { path in
                path.move(to: CGPoint(x: lifter.x + side * 5.5 * unit, y: lifter.hip))
                path.addLine(
                    to: CGPoint(
                        x: lifter.x + side * lifter.knee, y: lifter.hip + (shape.ground - lifter.hip) * 0.48))
                path.addLine(to: CGPoint(x: lifter.x + side * 9.5 * unit, y: shape.ground - 3.4 * unit))
            }
            context.stroke(leg, with: .color(color), style: rounded(9.4 + grown))
        }
        shoes(lifter, color: color, grown: grown, in: context)
        torso(lifter, color: color, grown: grown, in: context)
    }

    private func torso(
        _ lifter: PartnerLiftShape.Lifter, color: Color, grown: CGFloat = 0, in context: GraphicsContext
    ) {
        let top = lifter.shoulder + 3 * unit
        let path = LandPainter.shape([
            CGPoint(x: lifter.x - 10.5 * unit, y: top), CGPoint(x: lifter.x + 10.5 * unit, y: top),
            CGPoint(x: lifter.x + 7 * unit, y: lifter.hip), CGPoint(x: lifter.x - 7 * unit, y: lifter.hip),
        ])
        context.fill(path, with: .color(color))
        context.stroke(path, with: .color(color), style: rounded(8 + grown))
    }

    private func shorts(_ lifter: PartnerLiftShape.Lifter, in context: GraphicsContext) {
        let kit = GraphicsContext.Shading.color(Color(light.lifter.kit))
        let waist = Path { path in
            path.move(to: CGPoint(x: lifter.x - 7 * unit, y: lifter.hip + unit))
            path.addLine(to: CGPoint(x: lifter.x + 7 * unit, y: lifter.hip + unit))
        }
        context.stroke(waist, with: kit, style: rounded(7))
        for side in Self.sides {
            let leg = Path { path in
                path.move(to: CGPoint(x: lifter.x + side * 5.2 * unit, y: lifter.hip + 2 * unit))
                path.addLine(
                    to: CGPoint(
                        x: lifter.x + side * (lifter.knee + 5 * unit) / 2,
                        y: lifter.hip + (shape.ground - lifter.hip) * 0.26))
            }
            context.stroke(leg, with: kit, style: rounded(10))
        }
    }

    private func shoes(
        _ lifter: PartnerLiftShape.Lifter, color: Color, grown: CGFloat = 0, in context: GraphicsContext
    ) {
        let sole = shape.ground - 2.4 * unit
        for side in Self.sides {
            let path = Path { path in
                path.move(to: CGPoint(x: lifter.x + side * 9.5 * unit, y: sole))
                path.addLine(to: CGPoint(x: lifter.x + side * 14.5 * unit, y: sole))
            }
            context.stroke(path, with: .color(color), style: rounded(6 + grown))
        }
    }

    private func fists(
        _ side: PartnerSide, fill: Color, edge: Color, in context: GraphicsContext
    ) {
        for hand in shape.lifter(side).hands {
            let fist = Path(
                ellipseIn: CGRect(x: hand.x - 5 * unit, y: hand.y - 5 * unit, width: 10 * unit, height: 10 * unit))
            context.fill(fist, with: .color(fill))
            context.stroke(fist, with: .color(edge), lineWidth: 1.1 * unit)
        }
    }

    fileprivate func rounded(_ width: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: width * unit, lineCap: .round, lineJoin: .round)
    }
}

/// The bar and its plates.
extension PartnerLiftPainter {
    /// Each side is loaded in the color of the person under it.
    fileprivate func bar(in context: GraphicsContext) {
        var turned = context
        let middle = shape.size.width / 2
        turned.translateBy(x: middle, y: shape.bar(at: middle))
        turned.rotate(by: .radians(shape.turn))
        let end = shape.plates + 19 * unit
        let steel = Path { path in
            path.move(to: CGPoint(x: -end, y: 0))
            path.addLine(to: CGPoint(x: end, y: 0))
        }
        turned.stroke(steel, with: .color(light.line), style: rounded(5))
        turned.stroke(steel, with: .color(.white.mix(with: light.near.shade, by: 0.2)), style: rounded(3))
        for side in PartnerSide.allCases {
            let color = side == .me ? PlateColor.blue : friend
            plate(at: side.sign * shape.plates, size: CGSize(width: 9, height: 35), color: color, in: turned)
            plate(
                at: side.sign * (shape.plates + 9.5 * unit), size: CGSize(width: 7.5, height: 27), color: color,
                in: turned)
        }
    }

    /// A plate edge on; with no color, a dashed one still to be brought.
    private func plate(at x: CGFloat, size: CGSize, color: PlateColor?, in context: GraphicsContext) {
        let frame = CGRect(
            x: x - size.width * unit / 2, y: -size.height * unit / 2, width: size.width * unit,
            height: size.height * unit)
        let edge = Path(roundedRect: frame, cornerRadius: 2.6 * unit)
        guard let color else {
            context.fill(edge, with: .color(.white.opacity(0.55)))
            context.stroke(
                edge, with: .color(.white), style: StrokeStyle(lineWidth: 1.8 * unit, dash: [4 * unit, 3.4 * unit]))
            return
        }
        context.fill(edge, with: .color(color.fill))
        let shine = CGRect(
            x: frame.minX + 1.6 * unit, y: frame.minY + 3 * unit, width: 1.8 * unit, height: frame.height - 6 * unit)
        context.fill(Path(shine), with: .color(.white.opacity(0.28)))
        context.stroke(edge, with: .color(light.line), lineWidth: unit)
    }
}

extension Color {
    /// One of a lifter's inks.
    fileprivate init(_ ink: SIMD3<Double>) { self.init(red: ink.x, green: ink.y, blue: ink.z) }
}
