import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One lifter's trophies on shelves. The lifter's own open the story of each;
/// a friend's says only what they won, never against whom.
struct TrophyShelfScreen: View {
    let personID: String
    let sync: SyncService

    @Query private var states: [FriendsState]
    @State private var story: TrophyCountRecord?
    @State private var starting: RaceStart?

    var body: some View {
        let light = TrailLight(at: .now)
        LeadersReader { leaders in
            if let person = leaders.person(personID) {
                shelves(person, light: light).safeAreaBar(edge: .bottom) { button(person) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            Landscape(light: light, stage: .init(foot: 150, sun: .init(x: 0.5, y: 0.72))).clearStatusBar(on: light)
                .ignoresSafeArea()
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .sheet(item: $starting) { RaceStartSheet(start: $0, sync: sync) }
        .sheet(item: $story) { trophy in
            TrophyStorySheet(
                kind: trophy.kind, count: trophy.count, past: states.first?.challenges.past ?? [],
                months: states.first?.automatic.wins ?? [], sync: sync)
        }
    }

    private func shelves(_ person: Leaders.Person, light: TrailLight) -> some View {
        ScrollView {
            VStack(spacing: Space.s6) {
                VStack(spacing: Space.s2) {
                    LeaderFace(person: person, size: 72).overlay { Circle().stroke(.white, lineWidth: 3) }
                    LeaderHeadline(
                        measure: LeaderText.shelf(person),
                        title: person.won == 0
                            ? String(localized: "Win a challenge to fill it") : LeaderText.won(person.won),
                        light: light)
                }
                TrophyShelf(
                    cups(person), light: light, onOpen: person.me && person.won > 0 ? { open($0, person) } : nil)
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s4)
        }
    }

    /// Three still to win while there are none.
    private func cups(_ person: Leaders.Person) -> [TrophyShelf.Cup] {
        guard person.won > 0 else {
            return [TrophyKind.weekWon, .pushUpsWon, .milesWon].map {
                .init(id: $0.rawValue, mark: nil, name: $0.shortName, count: 0)
            }
        }
        return person.trophies.map {
            .init(id: $0.kind.rawValue, mark: $0.kind.mark, name: $0.kind.shortName, count: $0.count)
        }
    }

    private func open(_ id: String, _ person: Leaders.Person) {
        story = person.trophies.first { $0.kind.rawValue == id }
    }

    private func button(_ person: Leaders.Person) -> some View {
        LeaderButton(
            title: person.me ? String(localized: "New challenge") : String(localized: "Challenge \(person.name)"),
            systemImage: "flag.checkered"
        ) { starting = RaceStart(friendID: person.me ? nil : person.id) }
    }
}
