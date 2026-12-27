import SwiftUI

/// Small plates falling round a trophy just won. They keep clear of the
/// middle, where the cup and its words are, and stay where they land. It says nothing to VoiceOver.
public struct FallingPlates: View {
    /// Whether they have fallen in from the top of the screen.
    private let hasFallen: Bool

    public init(hasFallen: Bool) {
        self.hasFallen = hasFallen
    }

    /// One plate, by its place from 0 to 1.
    struct Plate: Equatable {
        let across: CGFloat
        let down: CGFloat
        let size: CGFloat
        /// How flat it looks, turned away as it falls.
        let turn: CGFloat
        let angle: Double
        let color: PlateColor
    }

    public var body: some View {
        GeometryReader { proxy in
            Canvas { context, size in
                for plate in Self.plates { paint(plate, in: context, size: size) }
            }
            .offset(y: hasFallen ? 0 : -proxy.size.height)
            .motion(.layout, value: hasFallen)
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// The same every time, spread by the golden ratio so none pile up.
    static let plates: [Plate] = {
        let colors: [PlateColor] = [.blue, .red, .yellow, .green, .purple]
        return (0..<44).compactMap { index in
            let step = CGFloat(index)
            let across = (step * 0.618).truncatingRemainder(dividingBy: 1)
            let down = 0.04 + 0.66 * step / 43
            // The words at the top, and the cup under them.
            guard !(0.2..<0.8 ~= across), across > 0.03, across < 0.97 else { return nil }
            return Plate(
                across: across, down: down, size: [9, 12, 16][index % 3], turn: [0.45, 0.7, 1][index / 3 % 3],
                angle: Double(index * 47 % 120) - 60, color: colors[index % colors.count])
        }
    }()

    private func paint(_ plate: Plate, in context: GraphicsContext, size: CGSize) {
        var falling = context
        falling.translateBy(x: plate.across * size.width, y: plate.down * size.height)
        falling.rotate(by: .degrees(plate.angle))
        falling.scaleBy(x: 1, y: plate.turn)
        let disc = { (share: CGFloat) in Path(ellipseIn: CGRect(center: .zero, radius: plate.size / 2 * share)) }
        falling.fill(disc(1), with: .color(plate.color.fill))
        falling.fill(disc(0.62), with: .color(.white.opacity(0.28)))
        falling.fill(disc(0.2), with: .color(.black.opacity(0.5)))
    }
}
