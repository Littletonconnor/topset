import SwiftUI

/// Marks round the top of the plate in the sky, one for each rep of a set to
/// answer. They light up one after another.
struct PlateNotches: View, Animatable {
    /// The plate.
    let sun: CGRect
    let count: Int
    /// From 0 to 1.
    var lit: Double

    var animatableData: Double {
        get { lit }
        set { lit = newValue }
    }

    /// How far round they go, clear of the mountains on both sides, and how far out.
    static let arc: Double = 2.6
    private static let out: CGFloat = 0.72

    var body: some View {
        Canvas { context, _ in
            let radius = sun.width / 2 * Self.out
            let tall = sun.width * 0.055
            let wide = min(sun.width * 0.031, radius * Self.arc / CGFloat(count) * 0.68)
            let mark = CGRect(x: -wide / 2, y: -tall / 2, width: wide, height: tall)
            for index in 0..<count {
                var turned = context
                turned.translateBy(x: sun.midX, y: sun.midY)
                turned.rotate(by: .radians(Self.angle(index, of: count)))
                turned.translateBy(x: 0, y: -radius)
                let shape = Path(roundedRect: mark, cornerRadius: wide * 0.34)
                turned.fill(shape, with: .color(.black.opacity(0.16)))
                let share = min(1, max(0, lit * Double(count) - Double(index)))
                guard share > 0 else { continue }
                turned.opacity = share
                turned.fill(
                    shape,
                    with: LandPainter.down(
                        [TrailLight.color(0x6DB9FF), Palette.accent], from: mark.minY, to: mark.maxY))
            }
        }
    }

    /// From straight up, in radians: the first on the left.
    static func angle(_ index: Int, of count: Int) -> Double {
        ((Double(index) + 0.5) / Double(max(count, 1)) - 0.5) * arc
    }
}
