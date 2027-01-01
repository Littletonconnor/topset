import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Past challenges: what the lifter won on a sky, a cup for each kind, then every result of the last year by month,
/// newest first, a row each. A row opens that result's page, and a cup its story. From a friend's page, only the ones
/// between the two of you.
struct PastRacesScreen: View {
    let sync: SyncService
    var with: ChallengesTogetherRoute?

    @Environment(\.skyTime) private var skyTime
    @Query private var states: [FriendsState]
    @State private var revealing: RaceResultRoute?
    @State private var story: TrophyCountRecord?
    /// Worked out when the results change, never in `body`.
    @State private var past = PastRaces.empty

    private var challenges: ChallengesRecord { states.first?.challenges ?? .empty }
    private var title: String {
        with.map { String(localized: "You and \($0.name)") } ?? String(localized: "Past challenges")
    }

    var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        SkyPage(title: title, light: light, spacing: Space.s5) { place in
            TrophySky(title: title, past: past, place: place, light: light, onOpen: with == nil ? { story = $0 } : nil)
        } rest: {
            if !past.extras.isEmpty { extras }
            // A month at a time as it scrolls in: a year of them is a long page.
            LazyVStack(alignment: .leading, spacing: Space.s5) {
                ForEach(past.months) { PastRaceMonth(month: $0) { revealing = RaceResultRoute(id: $0.id) } }
            }
        }
        .onChange(of: challenges, initial: true) { _, challenges in
            past = with.map { PastRaces(challenges, with: $0.friendID) } ?? PastRaces(challenges)
        }
        .sheet(item: $revealing) { route in RaceResultScreen(resultID: route.id, sync: sync) }
        .sheet(item: $story) { trophy in
            TrophyStorySheet(
                kind: trophy.kind, count: trophy.count, past: challenges.past,
                months: states.first?.automatic.wins ?? [], sync: sync)
        }
    }

    private var extras: some View {
        PastRaceRows(rows: past.extras) { trophy in
            Button {
                story = trophy
            } label: {
                PastRaceRow(
                    kind: trophy.kind, title: trophy.kind.shortName, isPlate: true
                ) {
                    Text(verbatim: TrophyStoryText.line(trophy.kind, trophy.count)).foregroundStyle(Palette.ink2)
                }
            }
        }
    }
}
