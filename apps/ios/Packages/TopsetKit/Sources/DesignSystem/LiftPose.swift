import SwiftUI

/// A moving drawing at one moment, placed in a scene and ready to paint.
struct LiftPose {
    private struct Part {
        let path: Path
        let ink: LiftMotionLayer.Ink
        /// How wide a line to clear around it; 0 for none.
        let line: CGFloat
    }

    private let parts: [Part]
    /// How far each plate the lifter holds has gone.
    let plates: [CGSize]

    /// - Parameters:
    ///   - pose: how far along the lift is, from 0 to 1.
    ///   - plates: the plates in the drawing.
    ///   - frame: where the drawing goes.
    init(_ motion: LiftMotion, at pose: Double, plates: [DrawingPlate], in frame: CGRect) {
        parts = motion.layers.map { layer in
            Part(
                path: Self.path(layer.points(at: pose), shapes: layer.shapes, in: frame), ink: layer.ink,
                line: layer.line(at: pose) * frame.width)
        }
        self.plates = zip(plates, motion.hubs).map { plate, hub in
            let middle = SIMD2(Double(plate.x), Double(plate.y))
            let gone = motion.layers[hub].moved(middle, at: pose) - middle
            return CGSize(width: gone.x * frame.width, height: gone.y * frame.height)
        }
    }

    private static func path(_ points: [SIMD2<Double>], shapes: [Int], in frame: CGRect) -> Path {
        Path { path in
            var start = 0
            for count in shapes {
                path.addLines(
                    points[start..<start + count].map {
                        CGPoint(x: frame.minX + $0.x * frame.width, y: frame.minY + $0.y * frame.height)
                    })
                path.closeSubpath()
                start += count
            }
        }
    }

    /// The whole figure in one color.
    func paintSolid(_ color: Color, in context: GraphicsContext) {
        for part in parts { context.fill(part.path, with: .color(color), style: FillStyle(eoFill: true)) }
    }

    /// The figure in its inks, with the thin lines between its parts clear.
    /// Clears what is behind it too, so paint it in a layer of its own.
    func paint(_ inks: LifterInks, in context: GraphicsContext) {
        var clear = context
        clear.blendMode = .destinationOut
        for part in parts {
            if part.line > 0 {
                clear.stroke(
                    part.path, with: .color(.black), style: StrokeStyle(lineWidth: part.line, lineJoin: .round))
            }
            let over = part.ink == .gap ? clear : context
            over.fill(part.path, with: .color(inks.color(part.ink)), style: FillStyle(eoFill: true))
        }
    }
}

extension LifterInks {
    fileprivate func color(_ ink: LiftMotionLayer.Ink) -> Color {
        switch ink {
        case .body: Self.color(body)
        case .kit: Self.color(kit)
        case .muscle: Self.color(muscle)
        // As far from the body's ink as it is in the drawings.
        case .far: Self.color(InkChange(from: .drawn, to: self)(Self.drawnFarSide))
        case .gap: .black
        }
    }

    private static func color(_ ink: SIMD3<Double>) -> Color {
        Color(.sRGB, red: ink.x, green: ink.y, blue: ink.z, opacity: 1)
    }
}
