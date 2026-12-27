import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Friends, pushed from its card on Today once the lifter has a friend: what
/// waits for an answer, the way into the leaderboard, then a titled section each for the challenges, the program
/// they share, each friend's last three months with their newest workout, and the week's trail. It reads the phone's copy,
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
    /// Each friend's three months in dots.
    @State private var dots: [String: DotWeeks] = [:]
    @State private var starting: RaceStart?
    @State private var leaders: Leaders?
    /// A record just taken from a friend.
    @State private var taken: RecordTaken?
    /// The record whose page is open.
    @State private var showing: RecordTaken?
    /// The invite being answered.
    @State private var answering: Race?
    /// What friends see, opened from the question about weights.
    @State private var showsSharing = false
    /// The result whose page is open.
    @State private var revealing: RaceResultRoute?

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
                if let state = states.first, state.hasFriends {
                    content(state)
                } else {
                    NoFriendsYet { adding = true }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("Friends")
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
        .refreshable { await sync.syncNow() }
        .onAppear { readOwn() }
        .onChange(of: states.first?.version) { readOwn() }
        .sheet(isPresented: $adding) { AddFriendsSheet(sync: sync, onSignIn: onSignIn) }
        .sheet(item: $starting) { start in RaceStartSheet(start: start, sync: sync, onSignIn: onSignIn) }
        .sheet(item: $answering) { race in RaceInviteSheet(race: race, sync: sync) }
        .sheet(isPresented: $showsSharing) { FriendSharingSheet(sync: sync) }
        .fullScreenCover(item: $showing) { RecordTakenScreen(taken: $0) }
        .fullScreenCover(item: $revealing) { route in RaceResultScreen(resultID: route.id, sync: sync) }
    }

    private func readOwn() {
        own = OwnWeek.read(in: context, for: states.first?.challenges ?? .empty)
        together = TogetherWeek.read(in: context)
        leaders = Leaders(states.first)
        taken = states.first.flatMap { RecordTaken.unseen($0) }
        dots = DotWeeks.all(states.first?.tab.people ?? [], monday: FriendsWeek.monday())
    }

    @ViewBuilder
    private func content(_ state: FriendsState) -> some View {
        let tab = state.tab
        let challenges = state.challenges
        let today = LocalDate.string(for: .now)
        let week = FriendsWeek(
            tab: tab, own: own, monday: FriendsWeek.monday(), sharesDays: state.sharing.days)
        let races = (challenges.running + challenges.invites).compactMap { Race($0, week: week) }
        let asked = races.filter { $0.stage == .asked }
        let result = FriendsHome.unseen(challenges, seen: state.seenResults, today: today)
        // What waits for the lifter comes first.
        if !asked.isEmpty || result != nil || taken != nil || state.asksForWeights || !state.runsTogether.asks.isEmpty {
            TitledSection("Waiting on you") {
                VStack(spacing: Space.s3) {
                    ForEach(asked) { race in
                        WaitingRow(.challenge(race) { answering = race }).cardSurface()
                    }
                    if let result {
                        RaceResultRow(result: result, colors: week.colors) {
                            revealing = RaceResultRoute(id: result.id)
                        }
                    }
                    if let taken { WaitingRow(.record(taken) { showing = taken }).cardSurface() }
                    if state.asksForWeights {
                        WaitingRow(
                            .weights(tab, more: { showsSharing = true }) { share in
                                FriendsBook(context: context).answerWeights(share)
                                sync.schedule()
                            }
                        ).cardSurface()
                    }
                    RanWithAsks(asks: state.runsTogether.asks, colors: week.colors, sync: sync)
                }
            }
        }
        if let leaders { LeaderboardCard(leaders: leaders) }
        ChallengesSection(
            races: races.filter { $0.stage != .asked },
            older: (challenges.running + challenges.invites).filter { Race.Kind($0.kind) == nil },
            groups: state.clubs.clubs.filter { $0.state == .joined }, hasPast: challenges.hasPast,
            colors: week.colors, today: today, sync: sync
        ) { starting = RaceStart() }
        if let together {
            TitledSection("Training together") { TogetherCard(week: together) }
        }
        FriendsMonths(week: week, dots: dots)
        // With a walks and runs challenge on, two of these faces are on a trail already.
        if week.showsTrail, !races.contains(where: { $0.kind == .distance && $0.stage == .on }) {
            TitledSection("This week’s trail") { trail(week, people: tab.people) }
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
