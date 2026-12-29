import Contracts
import DesignSystem
import Store
import SwiftUI

/// A challenge the lifter is in, on Today's shelf: one sent by hand, or one that starts itself.
enum ChallengeCard: Identifiable, Equatable {
    case race(Race)
    case automatic(Automatic)

    var id: String {
        switch self {
        case .race(let race): race.id
        case .automatic(let automatic): "automatic-\(automatic.id)"
        }
    }

    /// Everyone in it is on a trail, under way now.
    var isOnTrail: Bool {
        if case .race(let race) = self { race.kind == .distance && race.stage == .on } else { false }
    }

    /// Every challenge the lifter has said yes to: the ones under way, the soonest to end first and the
    /// closest first among those; then the ones still to start, and last the ones waiting for a friend's answer.
    static func all(
        _ challenges: ChallengesRecord, automatic: AutomaticChallengesRecord, week: FriendsWeek, today: String
    ) -> [ChallengeCard] {
        let running = challenges.running.compactMap { Race($0, week: week) }.filter { $0.to >= today }
        let on = running.filter { $0.from <= today }.map { (card: Self.race($0), to: $0.to, gap: $0.gap) }
        let alone = Automatic.running(automatic, colors: week.colors).map {
            (card: Self.automatic($0), to: $0.challenge.now?.to ?? "", gap: $0.gap)
        }
        let starting = running.filter { $0.from > today }.sorted { $0.from < $1.from }
        let sent = challenges.invites.compactMap { Race($0, week: week) }.filter { $0.stage == .sent }
            .sorted { $0.from < $1.from }
        return (on + alone).sorted { ($0.to, $0.gap) < ($1.to, $1.gap) }.map(\.card)
            + (starting + sent).map(Self.race)
    }
}

/// Every challenge the lifter is in, a card each to swipe through.
struct ChallengeShelf: View {
    let cards: [ChallengeCard]
    /// "2026-12-24".
    let today: String

    var body: some View {
        CardShelf(cards) { card in
            switch card {
            case .race(let race): RaceCard(race: race, today: today)
            case .automatic(let automatic): AutomaticCard(automatic: automatic, today: today)
            }
        }
    }
}
