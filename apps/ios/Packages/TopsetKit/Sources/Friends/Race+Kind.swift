import Contracts
import Foundation

extension Race {
    /// What a challenge is on, with the server's own kind for each.
    enum Kind: CaseIterable, Hashable {
        case workouts, lift, match, distance, minutes, relay, ball, bingo, sun

        /// As they are picked from: the ones on lifting, on cardio, and the ones that take either.
        static let lifting: [Self] = [.workouts, .lift, .match]
        static let cardio: [Self] = [.distance, .minutes, .relay]
        static let either: [Self] = [.ball, .bingo, .sun]

        /// One with rules of its own, which only the server keeps score of.
        var isGame: Bool {
            switch self {
            case .match, .relay, .ball, .bingo, .sun: true
            case .workouts, .lift, .distance, .minutes: false
            }
        }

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
        var usualDays: Int { self == .lift || self == .match ? 28 : 7 }
        var fewestDays: Int {
            switch self {
            case .lift: 14
            case .bingo, .match: 7
            case .sun: 5
            case .ball, .relay: 2
            case .workouts, .distance, .minutes: 1
            }
        }
    }
}
