import SwiftUI

/// A weight plate in an exercise's drawing, which the drawing has flat: its
/// steel hub and the light on its lip go over it. Where each one is was
/// measured ahead of time into `DrawingPlates.json`, as parts of the drawing's side.
nonisolated struct DrawingPlate: Decodable, Sendable {
    let x: CGFloat
    let y: CGFloat
    let radius: CGFloat
    /// Nothing in the drawing is in front of it, so its whole lip shows.
    let isClear: Bool

    /// The plates in each drawing that has any.
    static let held: [String: [DrawingPlate]] = ExerciseIconMap.read("DrawingPlates")

    /// - Parameter frame: where the drawing is.
    @MainActor
    func paint(on frame: CGRect, light: TrailLight, in context: GraphicsContext) {
        let center = CGPoint(x: frame.minX + frame.width * x, y: frame.minY + frame.height * y)
        let size = frame.width * radius
        let steel = light.steel
        func disc(_ share: CGFloat) -> Path {
            Path(
                ellipseIn: CGRect(
                    x: center.x - size * share, y: center.y - size * share, width: size * share * 2,
                    height: size * share * 2))
        }
        func lit(_ share: CGFloat, _ colors: [Color]) -> GraphicsContext.Shading {
            .linearGradient(
                Gradient(colors: colors), startPoint: CGPoint(x: center.x - size * share, y: center.y - size * share),
                endPoint: CGPoint(x: center.x + size * share, y: center.y + size * share))
        }
        if isClear {
            context.stroke(
                disc(0.93), with: lit(1, [steel.face.opacity(0.8), steel.face.opacity(0.12), steel.face.opacity(0.3)]),
                lineWidth: size * 0.05)
            context.stroke(disc(0.6), with: .color(steel.face.opacity(0.3)), lineWidth: size * 0.035)
        }
        context.fill(disc(0.24), with: lit(0.2, [steel.bright, steel.dark]))
        context.fill(disc(0.1), with: .color(light.line))
    }
}
