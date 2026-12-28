import Contracts
import DesignSystem
import Foundation

/// What a deck of cards says, and the drawn card for each one dealt.
enum DeckText {
    /// "push-ups", "squats", "lunges", "sit-ups".
    static func moves(_ suit: PlayingCard.Suit) -> String {
        switch suit {
        case .hearts: String(localized: "push-ups")
        case .spades: String(localized: "squats")
        case .diamonds: String(localized: "lunges")
        case .clubs: String(localized: "sit-ups")
        }
    }

    /// "8 squats".
    static func order(_ card: PlayingCardRecord) -> String { "\(card.reps) \(moves(suit(card.suit)))" }

    /// "Card 9 of 26".
    static func count(_ index: Int, of all: Int) -> String { String(localized: "Card \(index + 1) of \(all)") }

    static func card(_ card: PlayingCardRecord) -> PlayingCard {
        let mark =
            switch card.rank {
            case 1: "A"
            case 11: "J"
            case 12: "Q"
            case 13: "K"
            default: "\(card.rank)"
            }
        return playing(suit(card.suit), mark, reps: card.reps)
    }

    /// One of each suit, to show what the deck is.
    static let fan = [
        playing(.hearts, "9"), playing(.spades, "K"), playing(.diamonds, "4"), playing(.clubs, "A"),
    ]

    private static func playing(_ suit: PlayingCard.Suit, _ mark: String, reps: Int = 0) -> PlayingCard {
        let move =
            switch suit {
            case .hearts: "push-up"
            case .spades: "bodyweight-squat"
            case .diamonds: "bodyweight-lunge"
            case .clubs: "sit-up"
            }
        return PlayingCard(suit, mark, exerciseID: move, reps: reps)
    }

    private static func suit(_ suit: PlayingCardRecord.Suit) -> PlayingCard.Suit {
        switch suit {
        case .hearts: .hearts
        case .spades: .spades
        case .diamonds: .diamonds
        case .clubs: .clubs
        }
    }
}
