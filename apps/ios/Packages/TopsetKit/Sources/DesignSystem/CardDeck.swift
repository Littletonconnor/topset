import SwiftUI

/// One playing card: its suit, what is written on it and the exercise it asks for.
public struct PlayingCard: Hashable, Sendable {
    public enum Suit: String, CaseIterable, Sendable {
        case hearts, spades, diamonds, clubs

        public var symbol: String {
            switch self {
            case .hearts: "suit.heart.fill"
            case .spades: "suit.spade.fill"
            case .diamonds: "suit.diamond.fill"
            case .clubs: "suit.club.fill"
            }
        }

        /// As a real deck has them.
        public var isRed: Bool { self == .hearts || self == .diamonds }
    }

    let suit: Suit
    /// "8", "K".
    let mark: String
    /// A catalog slug such as "bodyweight-squat".
    let exerciseID: String
    /// How many of it.
    let reps: Int

    public init(_ suit: Suit, _ mark: String, exerciseID: String, reps: Int = 0) {
        self.suit = suit
        self.mark = mark
        self.reps = reps
        self.exerciseID = exerciseID
    }
}

/// A deck of cards in front of the plate in the sky: one of each suit fanned
/// out, or the card to do now on top of the ones still to come, with its move
/// on it. It says nothing to VoiceOver: the words beside it do.
public struct CardDeck: View {
    private let cards: [PlayingCard]
    private let left: Int
    private let light: TrailLight
    private let place: PicturePlace

    /// Four cards side by side, to show what the deck is.
    public init(fan: [PlayingCard], light: TrailLight, place: PicturePlace = .card) {
        (cards, left, self.light, self.place) = (fan, 0, light, place)
    }

    /// - Parameter left: how many come after it.
    public init(top: PlayingCard, left: Int, light: TrailLight, place: PicturePlace = .card) {
        (cards, self.left, self.light, self.place) = ([top], left, light, place)
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = CardDeckShape(room: PictureRoom(proxy.size, place: place), count: cards.count)
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    FieldPainter(size: size, light: light, horizon: shape.horizon, sun: shape.sun).paint(in: context)
                    LandPainter(size: size, light: light, sun: .zero).grain(in: context)
                }
                if cards.count == 1, let top = cards.first {
                    Canvas { context, _ in pack(under: shape, in: context) }
                    PlayingCardFace(card: top, width: shape.width, light: light)
                        .rotationEffect(.degrees(-1))
                        .position(shape.middle)
                        .id(top)
                        // The card before it flies off over it.
                        .zIndex(Double(left + 1))
                        .motionTransition(.deal)
                } else {
                    ForEach(Array(cards.enumerated()), id: \.element) { index, card in
                        PlayingCardFace(card: card, width: shape.width, light: nil)
                            .rotationEffect(.degrees(shape.turn(index)))
                            .position(shape.place(index))
                    }
                }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    /// The edges of the cards still to come, fewer as the deck runs out.
    private func pack(under shape: CardDeckShape, in context: GraphicsContext) {
        let size = CGSize(width: shape.width, height: shape.width * CardDeckShape.tall)
        let scale = shape.width / 232
        for place in stride(from: shape.pack(left), to: 0, by: -1) {
            let out = CGFloat(place)
            var card = context
            if place == shape.pack(left) {
                card.addFilter(.shadow(color: light.shadow.opacity(0.35), radius: 10 * scale, y: 8 * scale))
            }
            card.translateBy(
                x: shape.middle.x + (out * 1.5 + 4) * scale, y: shape.middle.y - (out * 0.9 + 2) * scale)
            card.rotate(by: .radians(0.1 - 0.008 * Double(CardDeckShape.mostEdges - place)))
            let edge = CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height)
            card.fill(
                Path(roundedRect: edge, cornerRadius: shape.width * 0.09),
                with: .color(TrailLight.color(place.isMultiple(of: 2) ? 0xD5DDE1 : 0xF5F7F8)))
        }
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        CardDeck(
            fan: [
                .init(.hearts, "9", exerciseID: "push-up"), .init(.spades, "K", exerciseID: "bodyweight-squat"),
                .init(.diamonds, "4", exerciseID: "bodyweight-lunge"), .init(.clubs, "A", exerciseID: "sit-up"),
            ], light: .day, place: .underWords(height: 140)
        )
        .frame(width: 224, height: 212)
        CardDeck(
            top: .init(.spades, "8", exerciseID: "bodyweight-squat", reps: 8), left: 17, light: .day,
            place: .screen(covered: 200, words: 80))
    }
}
