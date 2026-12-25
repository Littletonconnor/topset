import SwiftUI

/// A bingo card standing in the land in front of the plate in the sky, with a
/// plate on every square ticked and a finished row in gold. It says nothing to
/// VoiceOver: the words beside it do.
public struct BingoCard: View {
    private let squares: Set<Int>
    private let line: Set<Int>
    private let light: TrailLight
    private let place: PicturePlace

    /// - Parameters:
    ///   - squares: the ones ticked, 0 to 8 from the top left.
    ///   - line: three of them in a row.
    public init(squares: [Int], line: [Int] = [], light: TrailLight, place: PicturePlace = .card) {
        self.squares = Set(squares)
        self.line = Set(line)
        self.light = light
        self.place = place
    }

    public var body: some View {
        Canvas { context, size in
            let shape = BingoCardShape(room: PictureRoom(size, place: place))
            FieldPainter(size: size, light: light, horizon: shape.horizon, sun: shape.sun).paint(in: context)
            var raised = context
            raised.addFilter(.shadow(color: light.shadow.opacity(0.4), radius: 6, y: 5))
            raised.fill(Path(roundedRect: shape.card, cornerRadius: shape.square * 0.34), with: .color(.white))
            for index in 0..<9 { paint(index, on: shape, in: context) }
            LandPainter(size: size, light: light, sun: .zero).grain(in: context)
        }
        .accessibilityHidden(true)
    }

    private func paint(_ index: Int, on shape: BingoCardShape, in context: GraphicsContext) {
        let square = shape.square(index)
        let isTicked = squares.contains(index)
        let ink = line.contains(index) ? PlateColor.yellow.fill : PlateColor.blue.fill
        context.fill(
            Path(roundedRect: square, cornerRadius: shape.square * 0.2),
            with: .color(isTicked ? ink : TrailLight.color(0xE4EBEE)))
        guard isTicked else { return }
        // A plate from the front: its lip, its face and its bore.
        for (share, color) in [(0.33, Color.white), (0.25, ink), (0.21, .white), (0.07, ink)] {
            context.fill(
                Path(ellipseIn: CGRect(center: square.center, radius: shape.square * share)), with: .color(color))
        }
    }
}

/// Where the card and its squares go.
struct BingoCardShape: Equatable {
    /// One square's side.
    let square: CGFloat
    let card: CGRect
    let horizon: CGFloat
    /// The plate in the sky.
    let sun: CGRect

    /// Between the squares, as a part of one.
    private static let gap: CGFloat = 0.13
    /// The whole card, in squares.
    private static let across = 3 + gap * 4

    init(room: PictureRoom) {
        let size = room.size
        let side = room.isCard ? room.height * 0.64 : min(size.width * 0.72, room.height * 0.7)
        square = side / Self.across
        let middle = CGPoint(x: size.width / 2, y: room.top + room.height * (room.isCard ? 0.52 : 0.48))
        card = CGRect(center: middle, radius: side / 2)
        horizon = room.top + room.height * (room.isCard ? 0.84 : 0.8)
        sun = CGRect(center: middle, radius: side * (room.isCard ? 0.68 : 0.62))
    }

    func square(_ index: Int) -> CGRect {
        let step = square * (1 + Self.gap)
        return CGRect(
            x: card.minX + square * Self.gap + CGFloat(index % 3) * step,
            y: card.minY + square * Self.gap + CGFloat(index / 3) * step, width: square, height: square)
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        BingoCard(squares: [0, 4, 7], light: .day).frame(height: 150)
        BingoCard(squares: [0, 1, 4, 7], line: [1, 4, 7], light: .dusk, place: .screen(covered: 180, words: 60))
    }
}
