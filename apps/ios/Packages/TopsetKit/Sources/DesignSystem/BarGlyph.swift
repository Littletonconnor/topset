import SwiftUI

/// A loaded bar from the side, small enough to scan down a list: the fuller
/// the bar, the heavier the lift. Each plate has the height, width and colour
/// it has in the gym. It says nothing to VoiceOver: the weight beside it does.
public struct BarGlyph: View {
    private let plates: [WeightPlate]

    static let size = CGSize(width: 58, height: 20)

    /// - Parameter plates: what goes on each side, in any order.
    public init(plates: [WeightPlate]) {
        self.plates = WeightPlate.fitting(plates)
    }

    public var body: some View {
        Canvas { context, size in
            let middle = size.height / 2
            let steel = CGRect(x: 0, y: middle - 1.25, width: size.width, height: 2.5)
            context.fill(Path(roundedRect: steel, cornerRadius: 1.25), with: .color(Palette.ink3))
            let collar = CGRect(x: Self.collar - 2, y: middle - 3, width: 2, height: 6)
            context.fill(Path(roundedRect: collar, cornerRadius: 0.5), with: .color(Palette.ink3))
            for (plate, frame) in zip(plates, Self.frames(plates, height: size.height)) {
                let shape = Path(roundedRect: frame, cornerRadius: 1.2)
                context.fill(shape, with: .color(plate.color.fill))
                context.stroke(shape, with: .color(Palette.ink3), lineWidth: 0.5)
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .accessibilityHidden(true)
    }

    /// Where the sleeve starts.
    private static let collar: CGFloat = 12

    /// Each plate's place, heaviest against the collar.
    static func frames(_ plates: [WeightPlate], height: CGFloat) -> [CGRect] {
        let tallest = WeightPlate.sizes[0].radius
        // A full sleeve ends just inside the bar's end.
        let scale = (size.width - collar - 6) / BarLayout.room
        var x = collar
        return plates.map { plate in
            let size = WeightPlate.sizes[plate.size]
            let width = max(size.thickness * scale, 2.5)
            let tall = height * size.radius / tallest
            defer { x += width + 0.75 }
            return CGRect(x: x, y: (height - tall) / 2, width: width, height: tall)
        }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.s4) {
        BarGlyph(plates: [])
        BarGlyph(plates: [45, 25, 2.5].map { WeightPlate($0, metric: false) })
        BarGlyph(plates: [45, 45, 45, 10].map { WeightPlate($0, metric: false) })
        BarGlyph(plates: [25, 20, 15, 10, 5, 2.5].map { WeightPlate($0, metric: true) })
    }
    .padding()
    .background(Palette.surface1)
}
