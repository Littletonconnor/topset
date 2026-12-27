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

    public init(_ suit: Suit, _ mark: String, exerciseID: String) {
        self.suit = suit
        self.mark = mark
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
                    ForEach(0..<min(left, 2), id: \.self) { index in
                        blank(width: shape.width)
                            .rotationEffect(.degrees(Double(index + 1) * 3))
                            .position(x: shape.middle.x + CGFloat(index + 1) * 5, y: shape.middle.y - 3)
                    }
                    PlayingCardFace(card: top, width: shape.width, light: light)
                        .rotationEffect(.degrees(-1))
                        .position(shape.middle)
                        .id(top)
                        .motionTransition(.slide(.leading))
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

    private func blank(width: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: width * 0.09)
            .fill(.white)
            .frame(width: width, height: width * CardDeckShape.tall)
            .shadow(color: light.shadow.opacity(0.3), radius: width * 0.03, y: width * 0.015)
    }
}

/// A card from the front, with its number in two corners and its move or its suit in the middle.
private struct PlayingCardFace: View {
    let card: PlayingCard
    let width: CGFloat
    /// The light on the move drawn on it; nil shows the suit instead.
    let light: TrailLight?

    var body: some View {
        let size = CGSize(width: width, height: width * CardDeckShape.tall)
        ZStack {
            RoundedRectangle(cornerRadius: width * 0.09).fill(.white)
                .shadow(color: .black.opacity(0.28), radius: width * 0.06, y: width * 0.03)
            if let light {
                LitLifter(
                    drawing: ExerciseIconMap.drawing(for: card.exerciseID), light: light,
                    layout: LiftSceneLayout(
                        size: size, across: 0.5, share: 1, clear: size.height * 0.24, tallest: width * 0.72))
            } else {
                Image(systemName: card.suit.symbol).font(.system(size: width * 0.44)).foregroundStyle(ink)
            }
        }
        .overlay(alignment: .topLeading) { corner }
        .overlay(alignment: .bottomTrailing) { corner.rotationEffect(.degrees(180)) }
        .frame(width: size.width, height: size.height)
    }

    private var corner: some View {
        VStack(spacing: 0) {
            Text(verbatim: card.mark).font(.system(size: width * 0.2, weight: .bold))
            Image(systemName: card.suit.symbol).font(.system(size: width * 0.12))
        }
        .foregroundStyle(ink)
        .padding(width * 0.05)
    }

    private var ink: Color { TrailLight.color(card.suit.isRed ? 0xD7322B : 0x14242C) }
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
            top: .init(.spades, "8", exerciseID: "bodyweight-squat"), left: 17, light: .day,
            place: .screen(covered: 200, words: 80))
    }
}
