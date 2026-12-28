import SwiftUI

/// A month's or a year's training as one plate that rolls in and stands on the land: a notch cut in its rim for every
/// day trained, its weeks or months clockwise from the top. It says nothing to VoiceOver: the words beside it do.
public struct NotchedPlate: View {
    private let parts: [Int]
    private let letters: String
    private let light: TrailLight

    /// Its middle from the trailing edge, and its radius.
    private var trailing: CGFloat { radius + 18 }
    private let radius: CGFloat
    private static let foot: CGFloat = 20

    /// - Parameters:
    ///   - parts: the days trained in each week or month, in order.
    ///   - letters: cast on its face: "2026".
    public init(parts: [Int], letters: String, light: TrailLight) {
        self.parts = parts
        self.letters = letters
        self.light = light
        radius = 62
    }

    /// A plate with nothing but a count cast on it, large: "100".
    init(count: String, light: TrailLight) {
        parts = []
        letters = count
        self.light = light
        radius = 50
    }

    public var body: some View {
        ZStack {
            Landscape(
                light: light,
                stage: .init(foot: Self.foot, up: Self.foot + radius, trailing: trailing, radius: radius * 1.24))
            Arriving { progress in
                Canvas { context, size in paint(progress, size: size, in: context) }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    private func paint(_ progress: Double, size: CGSize, in context: GraphicsContext) {
        let rolled = Turns.share(0, of: 2, at: progress)
        let still = CGFloat((1 - rolled) * (1 - rolled)) * (trailing + radius)
        let middle = CGPoint(
            x: size.width - trailing + still, y: size.height - Self.foot - radius + 4)
        GroundShadow(
            middle: CGPoint(x: middle.x, y: size.height - Self.foot + 4), reach: radius * 0.8, light: light
        )
        .paint(in: context)
        var plate = context
        plate.translateBy(x: middle.x, y: middle.y)
        // It rolls as far round as it goes along.
        plate.rotate(by: .radians(Double(still / radius)))
        BumperFace(color: PlateColor.blue.fill, letters: letters, isLetteredInside: !parts.isEmpty, light: light)
            .paint(at: .zero, radius: radius, in: plate)
        let cut = Turns.share(1, of: 2, at: progress)
        for (place, angle) in Self.notches(parts).enumerated() {
            let share = min(1, max(0, cut * Double(parts.reduce(0, +)) - Double(place)))
            guard share > 0 else { continue }
            var turned = plate
            turned.rotate(by: .radians(angle))
            let tall = radius * 0.13 * CGFloat(share)
            turned.fill(
                Path(CGRect(x: -0.9, y: -radius * 0.985, width: 1.8, height: tall)),
                with: .color(.white.opacity(0.92)))
        }
    }

    /// Each notch from straight up, in radians: a part's days spread evenly over its share of the rim, with a gap
    /// between parts.
    static func notches(_ parts: [Int]) -> [Double] {
        let share = 2 * Double.pi / Double(max(parts.count, 1))
        return parts.enumerated().flatMap { part, days in
            (0..<max(days, 0)).map { day in
                (Double(part) + 0.08 + 0.84 * (Double(day) + 0.5) / Double(days)) * share
            }
        }
    }
}

#Preview {
    VStack {
        NotchedPlate(parts: [11, 10, 13, 12, 9, 8, 12, 13, 11, 11, 14, 13], letters: "2026", light: .day)
        NotchedPlate(parts: [3, 4, 0, 4, 2], letters: "NOV", light: .dusk)
    }
    .frame(height: 300)
}
