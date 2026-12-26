import SwiftUI

/// An exercise's drawing against the light: dark, its worked muscles bright,
/// a bright edge where the plate behind it catches it, steel in the plates it
/// holds, and its shadow on the ground. It fills the scene, and `layout` says where the lifter stands.
/// Part way through a lift the drawing is bent to where the lifter is.
struct LitLifter: View {
    let drawing: String
    let light: TrailLight
    let layout: LiftSceneLayout
    /// The lift and how far along it is, from 0 to 1. Nil shows the drawing as it is.
    var lift: (motion: LiftMotion, at: Double)?

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let change = InkChange(from: contrast == .increased ? .drawnHighContrast : .drawn, to: light.lifter)
        Canvas { context, _ in
            let place = layout.place(feet: DrawingFeet.height(of: drawing))
            let frame = CGRect(x: place.width, y: place.height, width: layout.figure, height: layout.figure)
            if !layout.indoors {
                GroundShadow(
                    middle: CGPoint(x: frame.midX, y: layout.ground + 0.5), reach: layout.figure * 0.34, light: light
                )
                .paint(in: context)
            }
            let plates = DrawingPlate.held[drawing] ?? []
            let pose = lift.map { LiftPose($0.motion, at: $0.at, plates: plates, in: frame) }
            // The still copies are left alone while the lifter moves: each costs a drawing.
            let still = pose == nil ? StillCopies(in: context) : nil
            guard pose != nil || still != nil else { return }
            // The edge facing the plate: the whole figure in light, under itself moved away from it.
            fill(color: light.rim, context) { whole in
                pose?.paintSolid(light.rim, in: whole)
                if let still { whole.draw(still.edge, in: frame) }
            }
            let width = max(0.9, layout.figure / 92)
            var figure = context
            figure.clipToLayer { covered in
                covered.translateBy(x: width, y: width * 0.8)
                fill(color: .black, covered) { whole in
                    pose?.paintSolid(.black, in: whole)
                    if let still { whole.draw(still.solid, in: frame) }
                }
            }
            // A lift can reach out of its drawing's square.
            let all = Path(still == nil ? CGRect(origin: .zero, size: layout.size) : frame.insetBy(dx: -9, dy: -9))
            figure.fill(all, with: .color(light.line))
            if let pose {
                figure.drawLayer { pose.paint(light.lifter, in: $0) }
            } else if let still {
                var inked = figure
                inked.addFilter(.colorMatrix(change.matrix))
                inked.draw(still.drawn, in: frame)
            }
            figure.fill(all, with: form(in: frame))
            // Not clipped: a drawing leaves its plates' middles open, and the hub closes them.
            for (index, plate) in plates.enumerated() {
                let gone = pose?.plates[index] ?? .zero
                plate.paint(on: frame.offsetBy(dx: gone.width, dy: gone.height), light: light, in: context)
            }
        } symbols: {
            // The light drawing whatever the phone's appearance: `InkChange` starts from its inks.
            image.renderingMode(.original).resizable().scaledToFit().square(layout.figure).tag(Copy.drawn)
            image.renderingMode(.template).resizable().scaledToFit().square(layout.figure)
                .foregroundStyle(.black).tag(Copy.solid)
            image.renderingMode(.template).resizable().scaledToFit().square(layout.figure)
                .foregroundStyle(light.rim).tag(Copy.edge)
        }
    }

    private var image: Image { Image("exercise-\(drawing)", bundle: .module).interpolation(.high) }

    /// Brighter toward the light, darker away from it, over the whole lifter.
    private func form(in frame: CGRect) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(colors: [light.rim.opacity(0.12), light.rim.opacity(0), light.line.opacity(0.25)]),
            startPoint: CGPoint(x: frame.minX + frame.width * 0.2, y: frame.minY),
            endPoint: CGPoint(x: frame.minX + frame.width * 0.8, y: frame.maxY))
    }

    /// The whole figure in one color, with the thin gaps between its parts
    /// closed, so the land never shows through the lifter.
    private func fill(color: Color, _ context: GraphicsContext, figure: (GraphicsContext) -> Void) {
        var closed = context
        closed.addFilter(.alphaThreshold(min: 0.26, color: color))
        closed.addFilter(.blur(radius: layout.figure * 0.012))
        closed.drawLayer { figure($0) }
        // A bar thinner than the blur would be gone without this.
        figure(context)
    }
}

private enum Copy { case drawn, solid, edge }

/// The drawing as it is, once in its inks and twice in one color.
private struct StillCopies {
    let drawn: GraphicsContext.ResolvedSymbol
    let solid: GraphicsContext.ResolvedSymbol
    let edge: GraphicsContext.ResolvedSymbol

    init?(in context: GraphicsContext) {
        guard let drawn = context.resolveSymbol(id: Copy.drawn), let solid = context.resolveSymbol(id: Copy.solid),
            let edge = context.resolveSymbol(id: Copy.edge)
        else { return nil }
        self.drawn = drawn
        self.solid = solid
        self.edge = edge
    }
}

extension View {
    fileprivate func square(_ side: CGFloat) -> some View {
        frame(width: side, height: side).environment(\.colorScheme, .light)
    }
}
