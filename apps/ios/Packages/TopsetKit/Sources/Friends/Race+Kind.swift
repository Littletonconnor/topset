import Contracts
import Foundation

extension Race {
    /// What a challenge is on, with the server's own kind for each.
    enum Kind: CaseIterable, Hashable {
        case pushUps, mostReps, deck, hang, workouts, lift, match
        case mile, firstMiles, distance, minutes, relay, ball, bingo, sun

        /// As they are picked from: the ones on lifting, on cardio, and the ones that take either.
        static let lifting: [Self] = [.pushUps, .mostReps, .deck, .hang, .workouts, .lift, .match]
        static let cardio: [Self] = [.mile, .firstMiles, .distance, .minutes, .relay]
        static let either: [Self] = [.ball, .bingo, .sun]

        /// One with rules of its own, which only the server keeps score of.
        var isGame: Bool {
            switch self {
            case .match, .relay, .ball, .bingo, .sun: true
            default: false
            }
        }

        /// One thing to do, named by how it is won, with a number for each person.
        var isFeat: Bool {
            switch self {
            case .pushUps, .mostReps, .deck, .hang, .mile, .firstMiles: true
            default: false
            }
        }

        /// Whoever gets there first wins, and it is over.
        var isFirstThere: Bool { self == .pushUps || self == .firstMiles }

        /// The fewest seconds win, and not the most of something.
        var isTimed: Bool { self == .deck || self == .mile }

        /// Everyone wins it or no one does.
        var isTogether: Bool { self == .sun || self == .relay }

        var challenge: ChallengeKind {
            switch self {
            case .workouts: .week
            case .lift: .duel
            case .distance: .miles
            case .minutes: .minutes
            case .ball: .ball
            case .bingo: .bingo
            case .sun: .sun
            case .relay: .relay
            case .match: .match
            case .pushUps: .pushUps
            case .mostReps: .mostReps
            case .deck: .deck
            case .hang: .hang
            case .mile: .fastestMile
            case .firstMiles: .firstMiles
            }
        }

        init?(_ kind: ChallengeKind) {
            guard let same = Self.allCases.first(where: { $0.challenge == kind }) else { return nil }
            self = same
        }

        init?(_ kind: ChallengeResultRecord.Kind) {
            // A result keeps its challenge's name; only the older kinds split theirs up.
            guard let same = ChallengeKind(rawValue: kind.rawValue).flatMap(Self.init) else { return nil }
            self = same
        }

        /// How many days one runs unless the lifter picks, and the fewest the server takes.
        var usualDays: Int { self == .lift || self == .match || self == .firstMiles ? 28 : 7 }
        var fewestDays: Int {
            switch self {
            case .lift: 14
            case .bingo, .match: 7
            case .sun: 5
            case .ball, .relay: 2
            default: 1
            }
        }
    }
}
