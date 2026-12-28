import SwiftUI

/// A muscle's sets as plates on a sleeve, seen edge on: a blue plate for each
/// set done and a pale one for each still to do, in a row or tall on a card. It says nothing to
/// VoiceOver: the words beside it do.
public struct SetSleeve: View {
    private let done: Int
    private let target: Int
    private let most: Int

    /// - Parameter most: the most plates any sleeve beside this one holds, so one plate is as wide on each of them.
    public init(done: Int, target: Int, most: Int = 0) {
        self.done = max(done, 0)
        self.target = max(target, 0)
        self.most = max(most, done, target)
    }

    public var body: some View {
        Arriving { progress in
            Canvas { context, size in
                let plates = Self.plates(max(done, target), of: most, in: size)
                let end = (plates.last?.maxX ?? Self.inset) + Self.inset
                let steel = max(3, size.height * 0.08)
                let sleeve = CGRect(x: 0, y: -steel / 2, width: end, height: steel)
                context.fill(
                    Path(roundedRect: sleeve.offsetBy(dx: 0, dy: size.height / 2), cornerRadius: steel / 2),
                    with: LandPainter.down(
                        [0xD5D9DF, 0x8A909B].map(TrailLight.color), from: (size.height - steel) / 2,
                        to: (size.height + steel) / 2))
                for (place, rest) in plates.enumerated() {
                    // Each one slides on from the end of the sleeve; a place still to fill is there from the start.
                    let share = place < done ? Turns.share(place, of: done, at: progress) : 1
                    guard share > 0 else { continue }
                    let plate = rest.offsetBy(dx: (end - rest.maxX) * (1 - share) * (1 - share), dy: 0)
                    let shape = Path(
                        roundedRect: plate, cornerRadius: min(max(2.6, size.height * 0.07), plate.width * 0.3))
                    guard place < done else {
                        context.fill(shape, with: .color(Palette.surface3))
                        continue
                    }
                    context.fill(
                        shape,
                        with: .linearGradient(
                            StackPainter.plate, startPoint: CGPoint(x: plate.minX, y: 0),
                            endPoint: CGPoint(x: plate.maxX, y: 0)))
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// The sleeve that shows at each end.
    private static let inset: CGFloat = 5

    /// Each plate's place, from the leading end, thin enough that `most` of them fit.
    static func plates(_ count: Int, of most: Int, in size: CGSize) -> [CGRect] {
        guard count > 0 else { return [] }
        let gap = max(2, size.height * 0.05)
        let room = (size.width - inset * 2 + gap) / CGFloat(max(most, count)) - gap
        let width = max(min(room, size.height * 0.4), 1)
        return (0..<count).map { place in
            CGRect(x: inset + CGFloat(place) * (width + gap), y: 0, width: width, height: size.height)
        }
    }
}

#Preview {
    VStack {
        SetSleeve(done: 12, target: 16).frame(height: 22)
        SetSleeve(done: 9, target: 10, most: 16).frame(height: 22)
        SetSleeve(done: 6, target: 10).frame(height: 84)
    }
    .frame(width: 180)
    .padding()
}
