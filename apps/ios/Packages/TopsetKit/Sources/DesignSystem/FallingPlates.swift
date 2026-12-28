import SwiftUI

/// Small plates falling round a trophy just won. They keep clear of the
/// middle, where the cup and its words are, and stay where they land. It says nothing to VoiceOver.
public struct FallingPlates: View {
    public init() {}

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
        Arriving { progress in
            Canvas { context, size in
                for (place, plate) in Self.plates.enumerated() {
                    // The lowest ones fall first, tumbling into place.
                    let share = Turns.share(Self.plates.count - 1 - place, of: Self.plates.count, at: progress)
                    paint(plate, over: LoadChange.height(falling: share), in: context, size: size)
                }
            }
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
                across: across, down: down, size: [13, 18, 25][index % 3], turn: [0.45, 0.7, 1][index / 3 % 3],
                angle: Double(index * 47 % 120) - 60, color: colors[index % colors.count])
        }
    }()

    /// - Parameter over: how far it still has to fall, from 1 over the screen to 0.
    private func paint(_ plate: Plate, over: Double, in context: GraphicsContext, size: CGSize) {
        var falling = context
        falling.translateBy(
            x: plate.across * size.width, y: plate.down * size.height - over * (size.height * plate.down + plate.size))
        falling.rotate(by: .degrees(plate.angle + over * 160))
        falling.scaleBy(x: 1, y: plate.turn)
        let disc = { (share: CGFloat) in Path(ellipseIn: CGRect(center: .zero, radius: plate.size / 2 * share)) }
        // Its edge shows under it as it tips.
        var edge = falling
        edge.translateBy(x: 0, y: plate.size * 0.13)
        edge.fill(disc(1), with: .color(plate.color.fill.mix(with: .black, by: 0.4)))
        falling.fill(
            disc(1),
            with: LandPainter.down(
                [plate.color.fill.mix(with: .white, by: 0.25), plate.color.fill.mix(with: .black, by: 0.12)],
                from: -plate.size / 2, to: plate.size / 2))
        falling.stroke(disc(0.74), with: .color(.white.opacity(0.35)), lineWidth: plate.size * 0.05)
        falling.fill(disc(0.4), with: .color(TrailLight.color(0xD5D9DF)))
        falling.fill(disc(0.17), with: .color(.black.opacity(0.65)))
    }
}
