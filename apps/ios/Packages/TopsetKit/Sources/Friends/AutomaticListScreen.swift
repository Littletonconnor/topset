import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The page of switches, pushed from Friends.
struct AutomaticListRoute: Hashable {}

/// Automatic challenges: a switch for each one that starts itself every week or month, with the friends who
/// have it on. A switch saves on the phone at once and syncs behind it. One that is running says how the lifter stands and opens its page.
struct AutomaticListScreen: View {
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    @State private var record = AutomaticChallengesRecord.off
    @State private var people: [FriendRecord] = []
    @State private var colors: [String: PlateColor] = [:]

    var body: some View {
        let light = TrailLight(at: .now)
        LeaderPage(title: String(localized: "Automatic challenges"), light: light, backdrop: .track(lanes)) {
            Text("Automatic challenges").font(.topsetTitle1).foregroundStyle(light.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Space.s4)
                .accessibilityAddTraits(.isHeader)
            Color.clear.frame(height: LeaderPage<EmptyView, EmptyView>.trackHeight).accessibilityHidden(true)
        } rest: {
            Text(
                "Turn one on and it starts itself every time, with every friend who has it on. They see how you’re doing in it."
            )
            .font(.topsetBody).foregroundStyle(Palette.ink)
            .fixedSize(horizontal: false, vertical: true)
            section("Every week", .week)
            section("Every month", .month)
        }
        .toolbar(.hidden, for: .tabBar)
        .onChange(of: states.first?.version, initial: true) { read() }
        .task { await sync.refreshAutomatic() }
    }

    private func section(_ title: LocalizedStringKey, _ every: AutomaticChallengesRecord.Every) -> some View {
        let challenges = record.challenges.filter { $0.every == every }
        return TitledSection(title) {
            VStack(spacing: 0) {
                ForEach(challenges) { challenge in
                    if challenge.id != challenges.first?.id { Divider().padding(.leading, 68) }
                    AutomaticRow(
                        automatic: Automatic(challenge: challenge, colors: colors), friends: friends(in: challenge),
                        today: LocalDate.string(for: .now), isOn: binding(challenge))
                }
            }
            .cardSurface()
        }
    }

    private func read() {
        guard let state = states.first else { return }
        record = state.automatic
        people = state.tab.people
        colors = FriendsWeek.colors(people)
    }

    private func friends(in challenge: AutomaticChallengesRecord.Challenge) -> [Race.Side] {
        challenge.friends.compactMap { id in
            people.first { $0.athleteID == id }.map {
                Automatic.side((id, $0.displayName, false), colors: colors, place: 1)
            }
        }
    }

    /// The lifter and their first friends, a lane each.
    private var lanes: [Race.Side] {
        let first = people.filter(\.me) + people.filter { !$0.me }.prefix(3)
        return zip(first, Self.along).enumerated().map { place, entry in
            var side = Automatic.side(
                (entry.0.athleteID, entry.0.displayName, entry.0.me), colors: colors, place: place)
            side.minutes = entry.1
            return side
        }
    }

    /// Where each face stands on the track.
    private static let along = [70, 95, 50, 25]

    private func binding(_ challenge: AutomaticChallengesRecord.Challenge) -> Binding<Bool> {
        Binding(
            get: { challenge.on },
            set: { on in
                AutomaticBook(context: context).set(challenge.kind, on: on)
                sync.schedule()
            })
    }
}

/// One of them: its plate, its name, how it is going, who has it on, and the switch.
private struct AutomaticRow: View {
    let automatic: Automatic
    let friends: [Race.Side]
    let today: String
    @Binding var isOn: Bool

    @ScaledMetric(relativeTo: .body) private var faceSize: CGFloat = 24

    var body: some View {
        HStack(spacing: Space.s3) {
            if automatic.standings.isEmpty {
                words
            } else {
                NavigationLink(value: AutomaticRoute(kind: automatic.kind)) { words.contentShape(.rect) }
                    .buttonStyle(.plain)
            }
            Toggle(isOn: $isOn) { Text(verbatim: AutomaticText.name(automatic.kind)) }
                .labelsHidden()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: 60)
    }

    private var words: some View {
        HStack(spacing: Space.s3) {
            AutomaticPlate(kind: automatic.kind, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: AutomaticText.name(automatic.kind)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: AutomaticText.row(automatic, today: today)).font(.topsetFootnote)
                    .foregroundStyle(automatic.standings.count > 1 ? Palette.ink : Palette.ink2)
                if !friends.isEmpty {
                    HStack(spacing: -faceSize / 4) {
                        ForEach(friends.prefix(4)) { friend in
                            RaceFace(side: friend, size: faceSize)
                                .overlay { Circle().stroke(Palette.surface1, lineWidth: 1.5) }
                        }
                    }
                    .padding(.top, Space.s1)
                    .accessibilityElement()
                    .accessibilityLabel(Text("On for \(RaceText.who(friends))"))
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

/// The plate a kind goes by, the one on its cup.
struct AutomaticPlate: View {
    let kind: Automatic.Kind
    let size: CGFloat

    var body: some View {
        TrophyPlate(ChallengeText.trophySymbol(kind.trophy), color: ChallengeText.trophyColor(kind.trophy), size: size)
    }
}
