import SwiftUI

/// Draws a plate seen edge on, standing on a bar: lit along its top edge and its near side, with a dark outline.
struct PlateSlab {
    /// Its colour in the light, its own, and in the shade.
    struct Inks {
        let light: Color
        let face: Color
        let shade: Color

        init(_ color: Color) {
            light = color.mix(with: .white, by: 0.5)
            face = color
            shade = color.mix(with: .black, by: 0.36)
        }

        init(_ plate: PlateColor) { self.init(plate == .white ? TrailLight.color(0xF1F2F5) : plate.fill) }

        static let gold = Inks(Palette.recordShape)
        /// The clip at the end of a bar.
        static let clip = Inks(TrailLight.color(0x2A2A2E))
    }

    let width: CGFloat
    let height: CGFloat
    let inks: Inks

    /// Draws it with its middle at the start of `context`.
    func paint(in context: GraphicsContext) {
        let rect = CGRect(x: -width / 2, y: -height / 2, width: width, height: height)
        let outline = Path(roundedRect: rect, cornerRadius: min(3.5, width * 0.32))
        context.fill(
            outline,
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: inks.light, location: 0), .init(color: inks.face, location: 0.09),
                    .init(color: inks.face, location: 0.7), .init(color: inks.shade, location: 1),
                ]), startPoint: CGPoint(x: 0, y: rect.minY), endPoint: CGPoint(x: 0, y: rect.maxY)))
        context.fill(
            outline,
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: .white.opacity(0.28), location: 0), .init(color: .white.opacity(0), location: 0.3),
                    .init(color: .black.opacity(0), location: 0.75), .init(color: .black.opacity(0.28), location: 1),
                ]), startPoint: CGPoint(x: rect.minX, y: 0), endPoint: CGPoint(x: rect.maxX, y: 0)))
        context.stroke(outline, with: .color(TrailLight.color(0x082234).opacity(0.7)), lineWidth: 0.9)
        guard width > 5, height > 16 else { return }
        context.fill(
            Path(
                roundedRect: CGRect(x: -width * 0.24, y: rect.minY + 4, width: 1.1, height: height - 8),
                cornerRadius: 0.5), with: .color(.white.opacity(0.5)))
    }
}
