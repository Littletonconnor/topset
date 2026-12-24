import SwiftUI

/// An exercise's drawing against the light: dark, its worked muscles bright,
/// a bright edge where the plate behind it catches it, steel in the plates it
/// holds, and its shadow on the ground. It fills the scene, and `layout` says where the lifter stands.
struct LitLifter: View {
    let drawing: String
    let light: TrailLight
    let layout: LiftSceneLayout

    @Environment(\.colorSchemeContrast) private var contrast

    private enum Copy { case drawn, solid, edge }

    var body: some View {
        let change = InkChange(from: contrast == .increased ? .drawnHighContrast : .drawn, to: light.lifter)
        Canvas { context, _ in
            guard let drawn = context.resolveSymbol(id: Copy.drawn), let solid = context.resolveSymbol(id: Copy.solid),
                let edge = context.resolveSymbol(id: Copy.edge)
            else { return }
            let place = layout.place(feet: DrawingFeet.height(of: drawing))
            let frame = CGRect(x: place.width, y: place.height, width: layout.figure, height: layout.figure)
            if !layout.indoors {
                GroundShadow(
                    middle: CGPoint(x: frame.midX, y: layout.ground + 0.5), reach: layout.figure * 0.34, light: light
                )
                .paint(in: context)
            }
            // The edge facing the plate: the whole figure in light, under itself moved away from it.
            fill(edge, in: frame, color: light.rim, context)
            let width = max(0.9, layout.figure / 92)
            var figure = context
            figure.clipToLayer { covered in
                fill(solid, in: frame.offsetBy(dx: width, dy: width * 0.8), color: .black, covered)
            }
            let all = Path(frame.insetBy(dx: -9, dy: -9))
            figure.fill(all, with: .color(light.line))
            var inked = figure
            inked.addFilter(.colorMatrix(change.matrix))
            inked.draw(drawn, in: frame)
            figure.fill(all, with: form(in: frame))
            // Not clipped: a drawing leaves its plates' middles open, and the hub closes them.
            for plate in DrawingPlate.held[drawing] ?? [] { plate.paint(on: frame, light: light, in: context) }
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
    private func fill(
        _ solid: GraphicsContext.ResolvedSymbol, in frame: CGRect, color: Color, _ context: GraphicsContext
    ) {
        var closed = context
        closed.addFilter(.alphaThreshold(min: 0.26, color: color))
        closed.addFilter(.blur(radius: layout.figure * 0.012))
        closed.drawLayer { $0.draw(solid, in: frame) }
        // A bar thinner than the blur would be gone without this.
        context.draw(solid, in: frame)
    }
}

extension View {
    fileprivate func square(_ side: CGFloat) -> some View {
        frame(width: side, height: side).environment(\.colorScheme, .light)
    }
}
