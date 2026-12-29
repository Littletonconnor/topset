import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Friends, pushed from its card on Today once the lifter has a friend: a rack with a shelf for each of them and a
/// kettlebell for each workout in four weeks, then what waits for an answer, the way into the leaderboard, the
/// challenges, the program they share and the week's trail. A shelf opens that friend. It reads the phone's copy,
/// so it opens at once; sync keeps it fresh and pulling down reads it now.
/// Its pushes are registered by `FriendsHomeSection`, which owns the stack.
public struct FriendsScreen: View {
    let sync: SyncService
    private let onSignIn: () -> Void

    @Environment(\.modelContext) var context
    @Query private var states: [FriendsState]
    @State private var adding = false
    /// The running program's week with the friends on it.
    @State private var together: TogetherWeek?
    /// The lifter's own training this week.
    @State private var own = OwnWeek()
    @State private var home = FriendsHome.empty
    @State private var rack: WorkoutRack?
    @State private var starting: RaceStart?
    @State private var toast: ToastMessage?
    @AppStorage(WaitingHidden.key) private var hiddenWaiting: Data?
    @Environment(\.skyTime) private var skyTime
    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameters:
    ///   - sync: reads the tab when pulled down, and a friend's page when opened.
    ///   - onSignIn: opens sign-in, for adding friends without an account.
    public init(sync: SyncService, onSignIn: @escaping () -> Void) {
        self.sync = sync
        self.onSignIn = onSignIn
    }

    public var body: some View {
        Group {
            if let state = states.first, state.hasFriends { page(state) } else { empty }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                if states.first?.hasFriends == true {
                    Menu("Add", systemImage: "plus") {
                        Button("New challenge", systemImage: "flag.checkered") { starting = RaceStart() }
                        Button("Add friends", systemImage: "person.badge.plus") { adding = true }
                    }
                } else {
                    Button("Add friends", systemImage: "person.badge.plus") { adding = true }
                }
            }
        }
        .toast($toast)
        .onDisappear { toast = nil }
        .refreshable { await sync.syncNow() }
        .onAppear { readOwn() }
        .onChange(of: states.first?.version) { readOwn() }
        .sheet(isPresented: $adding) { AddFriendsSheet(sync: sync, onSignIn: onSignIn) }
        .sheet(item: $starting) { start in RaceStartSheet(start: start, sync: sync, onSignIn: onSignIn) }
    }

    private func readOwn() {
        guard let state = states.first else { return }
        own = OwnWeek.read(in: context, for: state.challenges)
        together = TogetherWeek.read(in: context)
        home = FriendsHome(
            key: state.version, tab: state.tab, challenges: state.challenges, today: LocalDate.string(for: .now),
            automatic: state.automatic, own: own, sharesDays: state.sharing.days, leaders: Leaders(state))
        rack = WorkoutRack(state.tab, week: home.week, sharesDays: state.sharing.days)
    }

    private var empty: some View {
        ScrollView {
            NoFriendsYet { adding = true }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("Friends")
    }

    private func page(_ state: FriendsState) -> some View {
        let light = TrailLight(at: skyTime ?? .now)
        let shelves = rack?.shelves ?? []
        return SkyPage(title: String(localized: "Friends"), light: light, spacing: Space.s5) { place in
            SkyHeader(
                shelves.isEmpty ? .land : .rack(shelves), place: place, light: light,
                opens: .page { FriendPageRoute(friendID: $0) }
            ) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Friends").font(.topsetLargeTitle).accessibilityAddTraits(.isHeader)
                    if let trained = FriendsText.trained(home.week.friends) {
                        Text(verbatim: trained).font(.topsetBody)
                    }
                }
            } ground: {
                if !shelves.isEmpty { RackCaption("A kettlebell for each workout in 4 weeks. Gold had a new best.") }
            }
        } rest: {
            content(state)
        }
    }

    @ViewBuilder
    private func content(_ state: FriendsState) -> some View {
        let challenges = state.challenges
        let week = home.week
        // What waits for the lifter comes first, in the list Today has.
        FriendsWaiting(sync: sync) { AnyView(WaitingSection(items: $0) { hide($0) }) }
        friends(week)
        if let leaders = home.leaders { LeaderboardStrip(leaders: leaders) }
        ChallengesSection(
            cards: home.cards, hasPast: challenges.hasPast,
            newest: challenges.past.first.map(ChallengeText.outcome),
            automaticOn: AutomaticText.howMany(state.automatic), today: home.today
        ) { starting = RaceStart() }
        if let together {
            TitledSection("Training together") { TogetherCard(week: together) }
        }
        // With a walks and runs challenge on, two of these faces are on a trail already.
        if week.showsTrail, !home.cards.contains(where: \.isOnTrail) {
            TitledSection("This week’s trail") { trail(week, people: state.tab.people) }
        }
    }

    /// ✕ on a card: it goes without an answer, with an Undo.
    private func hide(_ item: WaitingItem) {
        Motion.animate(.layout) { hiddenWaiting = WaitingHidden(hiddenWaiting).adding(item.id).stored }
        toast = .undo(String(localized: "Card hidden")) {
            Motion.animate(.layout) { hiddenWaiting = WaitingHidden(hiddenWaiting).removing(item.id).stored }
        }
    }

    /// Everyone the rack leaves out: whoever hides their workouts, or the way to all of them once it is full. Its
    /// words don't grow, so at the largest text everyone is here.
    @ViewBuilder
    private func friends(_ week: FriendsWeek) -> some View {
        let others = typeSize.isAccessibilitySize ? week.friends : rack?.without(week.friends) ?? []
        if others.count > WorkoutRack.most || others.contains(where: { $0.friend.week != nil }),
            !typeSize.isAccessibilitySize
        {
            SeeAllRow(title: String(localized: "All friends"), route: AllFriendsRoute())
                .cardSurface()
        } else if !others.isEmpty {
            FriendRows(friends: others, colors: week.colors)
        }
    }

    private func trail(_ week: FriendsWeek, people: [FriendRecord]) -> some View {
        NavigationLink(value: TrailRoute()) {
            WeekTrail(week: week, people: people, faceSize: 36)
                .frame(height: 150)
                .clipShape(.rect(cornerRadius: Radius.xl))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("This week’s trail"))
        .accessibilityValue(
            Text(verbatim: TrailStanding.own(week, me: people.first(where: \.me)?.athleteID) ?? "")
        )
        .accessibilityAddTraits(.isButton)
    }
}
