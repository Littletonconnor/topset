import Contracts
import Foundation

/// One entry in the list of challenges: a challenge, or a group that runs a
/// miles goal together every month (what a running club was). Both sit in
/// one list with one row shape: needs you, then running (soonest ending
/// first, a monthly group by the end of its month), then waiting.
enum ChallengeItem: Hashable, Identifiable {
    case challenge(ChallengeRecord)
    case monthly(ClubRecord)

    var id: String {
        switch self {
        case .challenge(let challenge): challenge.id
        case .monthly(let group): group.id
        }
    }

    var group: ChallengeRowText.Group {
        switch self {
        case .challenge(let challenge): ChallengeRowText.group(challenge)
        case .monthly(let group): group.state == .invited ? .needsYou : .running
        }
    }

    /// The day it ends, for order: a monthly group ends with its month.
    var endsOn: String {
        switch self {
        case .challenge(let challenge): challenge.endsOn
        case .monthly(let group): "\(group.month)-31"
        }
    }

    /// The non-empty groups in order, each soonest ending first.
    static func groups(_ challenges: ChallengesRecord, _ groups: ClubsRecord) -> [(
        ChallengeRowText.Group, [ChallengeItem]
    )] {
        let all =
            (challenges.invites + challenges.running).map(ChallengeItem.challenge)
            + groups.clubs.map(ChallengeItem.monthly)
        return [ChallengeRowText.Group.needsYou, .running, .waiting].compactMap { group in
            let rows = all.filter { $0.group == group }.sorted { ($0.endsOn, $0.id) < ($1.endsOn, $1.id) }
            return rows.isEmpty ? nil : (group, rows)
        }
    }

    /// Every entry in group order.
    static func ordered(_ challenges: ChallengesRecord, _ groups: ClubsRecord) -> [ChallengeItem] {
        Self.groups(challenges, groups).flatMap(\.1)
    }

    /// Whether nothing needs an answer or is running.
    static func isEmpty(_ challenges: ChallengesRecord, _ groups: ClubsRecord) -> Bool {
        ChallengeRowText.isEmpty(challenges) && groups.clubs.isEmpty
    }
}
