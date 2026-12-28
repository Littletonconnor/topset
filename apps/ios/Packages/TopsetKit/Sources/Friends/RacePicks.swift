import Contracts
import SwiftUI

/// The sections a new challenge is picked from.
enum RaceGroup: CaseIterable {
    case lifting, cardio, either

    var title: LocalizedStringKey {
        switch self {
        case .lifting: "Lifting"
        case .cardio: "Cardio"
        case .either: "Lifting or cardio"
        }
    }

    var kinds: [Race.Kind] {
        switch self {
        case .lifting: [.pushUps, .mostReps, .deck, .hang, .workouts, .lift, .match]
        case .cardio: [.mile, .firstMiles, .distance, .minutes, .relay]
        case .either: [.ball, .bingo, .sun]
        }
    }

    /// The ones New challenge opens on until the lifter has played others.
    var starters: [Race.Kind] {
        switch self {
        case .lifting: [.pushUps, .workouts]
        case .cardio: [.mile, .distance]
        case .either: [.ball, .bingo]
        }
    }
}

/// Which kinds a new challenge offers first: in each section the ones the
/// lifter played last, then its starters.
struct RacePicks {
    /// How the newest of each kind played ended, worded once so that drawing a tile formats nothing.
    private var last: [Race.Kind: String] = [:]
    /// The kinds played, the newest first.
    private var played: [Race.Kind] = []

    static let shown = 2

    /// - Parameter past: every result on the phone, newest first.
    init(past: [ChallengeResultRecord]) {
        for result in past {
            guard let kind = Race.Kind(result.kind), last[kind] == nil else { continue }
            last[kind] = Self.lastTime(result)
            played.append(kind)
        }
    }

    /// The two New challenge opens on.
    func first(_ group: RaceGroup) -> [Race.Kind] {
        let yours = yours(group)
        return Array((yours + group.starters.filter { !yours.contains($0) }).prefix(Self.shown))
    }

    /// Every one, the lifter's first.
    func all(_ group: RaceGroup) -> [Race.Kind] {
        let yours = yours(group)
        return yours + group.kinds.filter { !yours.contains($0) }
    }

    /// Who won last time, or for one not played yet what you do in it.
    func line(_ kind: Race.Kind) -> String { last[kind] ?? RaceText.hint(kind) }

    /// "You won, Dec 14", "Maya won, Dec 20", "Tied, Dec 14".
    static func lastTime(_ result: ChallengeResultRecord) -> String {
        let day = ChallengeText.day(result.to)
        let isTogether = Race.Kind(result.kind)?.isTogether == true
        switch result.outcome {
        case .won: return isTogether ? String(localized: "You did it, \(day)") : String(localized: "You won, \(day)")
        case .tied: return String(localized: "Tied, \(day)")
        case .lost:
            let winners = result.members.filter { $0.outcome == .won }.map { FriendsText.firstName($0.displayName) }
            return isTogether || winners.isEmpty
                ? String(localized: "Played \(day)") : String(localized: "\(RaceText.who(winners)) won, \(day)")
        }
    }

    private func yours(_ group: RaceGroup) -> [Race.Kind] { played.filter(group.kinds.contains) }
}
