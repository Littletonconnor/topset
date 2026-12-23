import SwiftUI

/// An exercise's drawing against the light: dark, its worked muscles bright,
/// a bright edge where the plate behind it catches it, and its shadow on the
/// ground. It fills the scene, and `layout` says where the lifter stands.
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
            shadow(of: solid, in: frame, context)
            fill(solid, in: frame, color: light.line, context)
            var inked = context
            inked.addFilter(.colorMatrix(change.matrix))
            inked.draw(drawn, in: frame)
            rim(edge, less: solid, in: frame, context)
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

    /// Falls away from the plate, short and flat on the ground.
    private func shadow(of solid: GraphicsContext.ResolvedSymbol, in frame: CGRect, _ context: GraphicsContext) {
        guard !layout.indoors else { return }
        var ground = context
        ground.opacity = 0.35
        ground.translateBy(x: 0, y: layout.ground)
        ground.concatenate(CGAffineTransform(a: 1, b: 0, c: 0.5, d: -0.12, tx: 0, ty: 0))
        ground.translateBy(x: 0, y: -layout.ground)
        ground.draw(solid, in: frame)
    }

    /// The whole figure in one color, with the thin gaps between its parts
    /// closed, so the land never shows through the lifter.
    private func fill(
        _ solid: GraphicsContext.ResolvedSymbol, in frame: CGRect, color: Color, _ context: GraphicsContext
    ) {
        var closed = context
        closed.addFilter(.alphaThreshold(min: 0.42, color: color))
        closed.addFilter(.blur(radius: layout.figure * 0.018))
        closed.drawLayer { $0.draw(solid, in: frame) }
    }

    /// The edge facing the light: the figure less itself moved away from it.
    private func rim(
        _ edge: GraphicsContext.ResolvedSymbol, less solid: GraphicsContext.ResolvedSymbol, in frame: CGRect,
        _ context: GraphicsContext
    ) {
        let width = max(1, layout.figure / 66)
        let away = frame.offsetBy(dx: width, dy: width * 0.75)
        context.drawLayer { layer in
            layer.draw(edge, in: frame)
            layer.blendMode = .destinationOut
            fill(solid, in: away, color: .black, layer)
            layer.draw(solid, in: away)
        }
    }
}

extension View {
    fileprivate func square(_ side: CGFloat) -> some View {
        frame(width: side, height: side).environment(\.colorScheme, .light)
    }
}
