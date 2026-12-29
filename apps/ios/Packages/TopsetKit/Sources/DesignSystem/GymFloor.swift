import SwiftUI

/// The lifter's own gym standing in a row: only what they train with. It says nothing to VoiceOver: the words round it
/// do.
public struct GymFloor: View {
    /// A piece of it, in the order they stand.
    public enum Piece: Equatable, Sendable {
        /// A weight stack on a cable.
        case cable
        /// A squat rack with a loaded bar, and the bench under it.
        case rack(hasBench: Bool)
        case bench, dumbbells, kettlebells
        /// For a lifter who trains with nothing but themselves.
        case mat
    }

    private let pieces: [Piece]
    private let light: TrailLight

    init(_ pieces: [Piece], light: TrailLight) {
        self.pieces = pieces
        self.light = light
    }

    public var body: some View {
        Canvas { context, size in
            let shape = GymFloorShape(width: size.width, pieces: pieces)
            let painter = GymKitPainter(light: light)
            for (piece, x) in zip(pieces, shape.places) {
                var stood = context
                stood.translateBy(x: x, y: size.height + 3)
                stood.scaleBy(x: shape.scale, y: shape.scale)
                painter.paint(piece, in: stood)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Draws each piece standing on the start of its context.
private struct GymKitPainter {
    let light: TrailLight

    private var steel: SteelInks { light.steel }
    private var kit: Color { RackInks(light).kit }
    private var edge: GraphicsContext.Shading { .color(TrailLight.color(0x04121C).opacity(0.8)) }

    func paint(_ piece: GymFloor.Piece, in context: GraphicsContext) {
        switch piece {
        case .cable: cable(in: context)
        case .rack(let hasBench):
            if hasBench { bench(in: context) }
            rack(in: context)
        case .bench: bench(in: context)
        case .dumbbells: dumbbells(in: context)
        case .kettlebells: kettlebells(in: context)
        case .mat:
            context.fill(
                Path(roundedRect: CGRect(x: -48, y: -7, width: 96, height: 8), cornerRadius: 4),
                with: .color(PlateColor.purple.fill))
        }
    }

    private func beam(_ rect: CGRect, in context: GraphicsContext) {
        let path = Path(roundedRect: rect, cornerRadius: 2)
        context.fill(path, with: .color(kit.mix(with: .white, by: 0.12)))
        context.stroke(path, with: edge, lineWidth: 0.8)
        // The side toward the light.
        let lit =
            rect.width > rect.height
            ? CGRect(x: rect.minX + 1, y: rect.minY + 1, width: rect.width - 2, height: 1.6)
            : CGRect(x: rect.minX + 1, y: rect.minY + 1, width: 1.6, height: rect.height - 2)
        context.fill(Path(lit), with: .color(kit.mix(with: .white, by: 0.42)))
    }

    private func post(_ x: CGFloat, _ height: CGFloat, width: CGFloat = 9, in context: GraphicsContext) {
        beam(CGRect(x: x - width / 2, y: -height, width: width, height: height), in: context)
    }

    private func pad(_ rect: CGRect, in context: GraphicsContext) {
        let blue = PlateSlab.Inks(Palette.accent)
        let path = Path(roundedRect: rect, cornerRadius: 5)
        context.fill(path, with: LandPainter.down([blue.light, blue.face, blue.shade], from: rect.minY, to: rect.maxY))
        context.stroke(path, with: edge, lineWidth: 0.9)
    }

    private func line(_ points: [(CGFloat, CGFloat)], _ color: Color, _ width: CGFloat, in context: GraphicsContext) {
        let path = Path { $0.addLines(points.map { CGPoint(x: $0.0, y: $0.1) }) }
        context.stroke(
            path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    private func rack(in context: GraphicsContext) {
        beam(CGRect(x: -46, y: -4, width: 92, height: 6), in: context)
        for x in [-40, 40] as [CGFloat] {
            post(x, 150, in: context)
            for hole in stride(from: 20, to: 140, by: 11) as StrideTo<CGFloat> {
                context.fill(
                    Path(ellipseIn: CGRect(center: CGPoint(x: x, y: -hole), radius: 1.4)),
                    with: .color(steel.bright.opacity(0.7)))
            }
        }
        beam(CGRect(x: -46, y: -152, width: 92, height: 9), in: context)
        line([(-80, -96), (80, -96)], kit, 6, in: context)
        line([(-80, -96), (80, -96)], steel.bright, 4, in: context)
        for side in [-1, 1] as [CGFloat] {
            var on = context
            on.translateBy(x: side * 60, y: -96)
            PlateSlab(width: 12, height: 84, inks: .init(PlateColor.blue)).paint(in: on)
            on.translateBy(x: side * 12, y: 0)
            PlateSlab(width: 9, height: 62, inks: .init(PlateColor.white)).paint(in: on)
            context.fill(
                Path(roundedRect: CGRect(x: side * 40 - 7, y: -94, width: 14, height: 6), cornerRadius: 2),
                with: .color(kit))
        }
    }

    private func bench(in context: GraphicsContext) {
        for x in [-28, 30] as [CGFloat] {
            post(x, 30, width: 7, in: context)
            beam(CGRect(x: x - 10, y: -4, width: 20, height: 5), in: context)
        }
        pad(CGRect(x: -44, y: -41, width: 90, height: 11), in: context)
    }

    private func dumbbells(in context: GraphicsContext) {
        for x in [-52, 52] as [CGFloat] { post(x, 92, width: 8, in: context) }
        for (shelf, height) in [84, 50, 18].enumerated() as EnumeratedSequence<[CGFloat]> {
            let radius = 8.5 + CGFloat(shelf) * 1.2
            for place in 0..<4 {
                let middle = CGPoint(x: -37 + CGFloat(place) * 25, y: 1 - height - radius)
                context.fill(
                    Path(ellipseIn: CGRect(center: middle, radius: radius)),
                    with: LandPainter.down(
                        [0x4B6572, 0x0A1E27].map(TrailLight.color), from: middle.y - radius, to: middle.y + radius))
                context.fill(
                    Path(ellipseIn: CGRect(center: middle, radius: radius * 0.55)), with: .color(Palette.plateBlue))
            }
            beam(CGRect(x: -56, y: -height, width: 112, height: 7), in: context)
        }
    }

    private func cable(in context: GraphicsContext) {
        beam(CGRect(x: -34, y: -5, width: 70, height: 7), in: context)
        for x in [-26, 12] as [CGFloat] { post(x, 158, in: context) }
        beam(CGRect(x: -32, y: -162, width: 86, height: 9), in: context)
        for plate in 0..<9 {
            var on = context
            on.translateBy(x: -7, y: -9.7 - CGFloat(plate) * 9.5)
            PlateSlab(width: 24, height: 8.6, inks: .init(Palette.accent)).paint(in: on)
        }
        line([(-7, -92), (-7, -150)], kit, 1.4, in: context)
        line([(46, -150), (46, -116)], kit, 1.4, in: context)
        for x in [-7, 46] as [CGFloat] {
            context.fill(
                Path(ellipseIn: CGRect(center: CGPoint(x: x, y: -152), radius: 6.5)), with: .color(steel.face))
        }
        let handle: [(CGFloat, CGFloat)] = [(24, -106), (36, -115), (56, -115), (64, -108)]
        line(handle, kit, 7, in: context)
        line(handle, steel.bright, 3.6, in: context)
    }

    private func kettlebells(in context: GraphicsContext) {
        for (x, scale) in [(-20, 1.05), (12, 1.35)] as [(CGFloat, CGFloat)] {
            var stood = context
            stood.translateBy(x: x, y: -2)
            stood.scaleBy(x: scale, y: scale)
            KettlebellMark(inks: .init(Palette.accent), light: light).paint(in: stood)
        }
    }
}

#Preview {
    VStack {
        GymFloor([.cable, .rack(hasBench: true), .dumbbells], light: .day)
        GymFloor([.kettlebells, .bench, .dumbbells], light: .night)
        GymFloor([.mat], light: .dusk)
    }
    .background(Color.cyan)
}
