import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Friends, pushed from its card on Today once the lifter has a friend: the
/// week's bar and trail, one row per friend with Cheer, challenges, and links
/// to strength, the latest workouts and past challenges. It reads the phone's copy,
/// so it opens at once; sync keeps it fresh and pulling down reads it now.
/// Its pushes are registered by `FriendsHomeSection`, which owns the stack.
public struct FriendsScreen: View {
    let sync: SyncService
    private let onSignIn: () -> Void

    @Environment(\.modelContext) var context
    @Query private var states: [FriendsState]
    @State private var adding = false
    /// The full bar's page, open.
    @State private var full: FullBar?
    /// The friend's workout open over the screen.
    @State private var opened: FriendWorkoutRecord?
    /// The lifter's own training this week.
    @State private var own = OwnWeek()
    @State var accepting: String?
    @State var starting: ChallengeStart?
    /// The result whose page is open.
    @State var revealing: ChallengeResultRoute?
    @State var refusal: String?

    /// - Parameters:
    ///   - sync: reads the tab when pulled down, and a friend's page when opened.
    ///   - onSignIn: opens sign-in, for adding friends without an account.
    public init(sync: SyncService, onSignIn: @escaping () -> Void) {
        self.sync = sync
        self.onSignIn = onSignIn
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                content(states.first?.tab ?? .empty)
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("Friends")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Add friends", systemImage: "person.badge.plus") { adding = true }
            }
        }
        .refreshable { await sync.syncNow() }
        .onAppear { own = OwnWeek.read(in: context) }
        .sheet(item: $opened) { workout in
            FriendWorkoutSheet(workout: workout, week: week(states.first?.tab ?? .empty), sync: sync)
        }
        .fullScreenCover(item: $full) { FullBarScreen(full: $0) }
        .sheet(isPresented: $adding) { AddFriendsSheet(sync: sync, onSignIn: onSignIn) }
        .sheet(item: $revealing) { route in ChallengeResultLookup(resultID: route.id, sync: sync) }
        .sheet(item: $starting) { start in
            ChallengeStartSheet(start: start, tab: states.first?.tab ?? .empty, sync: sync)
        }
        .alert(
            "This challenge can't start",
            isPresented: Binding(get: { refusal != nil }, set: { if !$0 { refusal = nil } })
        ) {
            Button("OK") { refusal = nil }
        } message: {
            Text(verbatim: refusal ?? "")
        }
    }

    @ViewBuilder
    private func content(_ tab: FriendsTabRecord) -> some View {
        if tab.people.allSatisfy(\.me) {
            EmptyCard(
                systemImage: "person.2", title: "Add a friend",
                message: "Share your link. Once a friend adds you, you’ll see each other’s week and new bests here."
            ) {
                CardButton("Add friends", systemImage: "person.badge.plus") { adding = true }
            }
        } else {
            let week = self.week(tab)
            RanWithAsksSection(asks: states.first?.runsTogether.asks ?? [], sync: sync)
            if let cheers = CheersText(tab, today: LocalDate.string(for: .now)) {
                CheersCard(cheers: cheers) { workout in cheerBack(workout, tab: tab) }
            }
            result(states.first)
            pictures(week, tab: tab)
            FriendNewsSection(
                tab: tab, week: week, onOpen: { opened = $0 }, onCheer: { cheerBack($0, tab: tab) })
            challenges(states.first)
            FriendsMoreCard(
                tab: tab, challenges: states.first?.challenges ?? .empty, month: states.first?.month)
        }
    }
}

extension FriendsScreen {
    private func week(_ tab: FriendsTabRecord) -> FriendsWeek {
        FriendsWeek(
            tab: tab, own: own, monday: FriendsWeek.monday(), sharesDays: states.first?.sharing.days ?? true)
    }

    @ViewBuilder
    private func pictures(_ week: FriendsWeek, tab: FriendsTabRecord) -> some View {
        if week.showsBar {
            let bar = WeekBar(week: week, named: true)
                .frame(height: 176)
                .cardSurface()
                .clipShape(.rect(cornerRadius: Radius.xl))
                .accessibilityElement(children: .combine)
            if let done = FullBar(week, tab: tab, monday: FriendsWeek.monday()) {
                Button {
                    full = done
                } label: {
                    bar
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens what the week added up to")
            } else {
                bar
            }
        }
        if week.showsTrail {
            NavigationLink(value: TrailRoute()) {
                WeekTrail(week: week, people: tab.people, faceSize: 36, named: true)
                    .frame(height: 150)
                    .clipShape(.rect(cornerRadius: Radius.xl))
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Trail, \(week.distance) walked and run this week"))
            .accessibilityAddTraits(.isButton)
        }
    }

    /// Cheers a friend's newest workout, or takes it back.
    func cheerBack(_ workout: FriendWorkoutRecord, tab: FriendsTabRecord) {
        guard let me = tab.people.first(where: \.me) else { return }
        FriendsBook(context: context).toggleCheer(
            workout, me: CheererRecord(athleteID: me.athleteID, displayName: me.displayName))
        sync.schedule()
    }
}

/// A friend's page, pushed from a row on the tab.
struct FriendPageRoute: Hashable {
    let friendID: String
}

/// Every screen Friends pushes from Home: Friends itself, a friend's page, a
/// challenge, the links under This week, the whole friend list and one lift's board.
struct FriendsDestinations: ViewModifier {
    let sync: SyncService
    let onSignIn: () -> Void
    let onTrackRun: () -> Void
    let sex: String?
    let people: [FriendRecord]

    func body(content: Content) -> some View {
        content
            .navigationDestination(for: FriendsScreenRoute.self) { _ in FriendsScreen(sync: sync, onSignIn: onSignIn) }
            .navigationDestination(for: TrailRoute.self) { _ in TrailScreen(sync: sync, onStart: onTrackRun) }
            .navigationDestination(for: FriendPageRoute.self) { route in
                FriendPageScreen(friendID: route.friendID, sync: sync)
            }
            .navigationDestination(for: ChallengeRoute.self) { route in
                ChallengeScreen(challengeID: route.challengeID, sync: sync)
            }
            .navigationDestination(for: ChallengesListRoute.self) { _ in ChallengesListScreen(sync: sync) }
            .navigationDestination(for: FriendsMoreRoute.self) { route in
                switch route {
                case .strength: StrengthScreen(sex: sex)
                case .latest: LatestScreen(sync: sync)
                case .past: PastChallengesScreen(sync: sync)
                case .recap(let month): RecapScreen(period: .month(of: month))
                }
            }
            .navigationDestination(for: ClubRoute.self) { route in ClubScreen(clubID: route.clubID, sync: sync) }
            .navigationDestination(for: FriendsListRoute.self) { _ in FriendsListScreen(people: people) }
            .navigationDestination(for: StrengthBoardRoute.self) { route in
                StrengthBoardScreen(exerciseID: route.exerciseID)
            }
    }
}
