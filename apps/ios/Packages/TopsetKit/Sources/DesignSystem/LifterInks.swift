import SwiftUI

/// The three inks a drawing of a lifter is made of, as RGB.
struct LifterInks: Equatable {
    let body: SIMD3<Double>
    let kit: SIMD3<Double>
    let muscle: SIMD3<Double>

    init(body: Int, kit: Int, muscle: Int) {
        self.body = Self.channels(body)
        self.kit = Self.channels(kit)
        self.muscle = Self.channels(muscle)
    }

    /// How the light drawings in `ExerciseIcons` are inked, and how they are with Increase Contrast on.
    static let drawn = LifterInks(body: 0xC7C7CC, kit: 0x48484A, muscle: 0x0A84FF)
    static let drawnHighContrast = LifterInks(body: 0x83838C, kit: 0x232328, muscle: 0x005BCC)

    /// The light drawings' ink for an arm or a leg on the lifter's other side.
    static let drawnFarSide = channels(0xE1E1E6)

    private static func channels(_ hex: Int) -> SIMD3<Double> {
        SIMD3(Double(hex >> 16 & 0xFF), Double(hex >> 8 & 0xFF), Double(hex & 0xFF)) / 255
    }
}

/// Re-inks a whole drawing in one step: what was `from`'s body, kit and
/// muscles becomes `to`'s, and every shade between two of them stays between
/// them, so the edges stay smooth.
struct InkChange: Equatable {
    /// What each of red, green and blue takes from the drawing's red, green and blue.
    let rows: [SIMD3<Double>]
    let offset: SIMD3<Double>

    init(from: LifterInks, to: LifterInks) {
        let kit = from.kit - from.body
        let muscle = from.muscle - from.body
        let kits = Self.dot(kit, kit)
        let muscles = Self.dot(muscle, muscle)
        let both = Self.dot(kit, muscle)
        let spread = kits * muscles - both * both
        // How much of the way to the kit's ink a color is, and to the muscles'.
        let toKit = (kit * muscles - muscle * both) / spread
        let toMuscle = (muscle * kits - kit * both) / spread
        rows = (0..<3).map { channel in
            toKit * (to.kit - to.body)[channel] + toMuscle * (to.muscle - to.body)[channel]
        }
        let moved = SIMD3(Self.dot(rows[0], from.body), Self.dot(rows[1], from.body), Self.dot(rows[2], from.body))
        offset = to.body - moved
    }

    func callAsFunction(_ color: SIMD3<Double>) -> SIMD3<Double> {
        SIMD3(Self.dot(rows[0], color), Self.dot(rows[1], color), Self.dot(rows[2], color)) + offset
    }

    /// For a canvas. The offset goes with the drawing's alpha, so what is clear stays clear.
    var matrix: ColorMatrix {
        var matrix = ColorMatrix()
        (matrix.r1, matrix.r2, matrix.r3) = (Float(rows[0].x), Float(rows[0].y), Float(rows[0].z))
        (matrix.g1, matrix.g2, matrix.g3) = (Float(rows[1].x), Float(rows[1].y), Float(rows[1].z))
        (matrix.b1, matrix.b2, matrix.b3) = (Float(rows[2].x), Float(rows[2].y), Float(rows[2].z))
        (matrix.r4, matrix.g4, matrix.b4) = (Float(offset.x), Float(offset.y), Float(offset.z))
        return matrix
    }

    private static func dot(_ one: SIMD3<Double>, _ other: SIMD3<Double>) -> Double { (one * other).sum() }
}
