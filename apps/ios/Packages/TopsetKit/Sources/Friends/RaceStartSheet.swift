import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Whom a challenge starts with: a friend already picked, or whoever comes first.
struct RaceStart: Identifiable {
    var friendID: String?
    var kind: Race.Kind = .workouts
    var id: String { friendID ?? "" }
}

/// Start a challenge on one screen: tap a face or several, tap what it is on, lifting
/// or cardio, then the first and last day, what it is for, and send. Each picture shows where everyone picked stands
/// this week. Raise the bar starts everyone at zero, and asks which lift on a second page.
struct RaceStartSheet: View {
    let sync: SyncService
    let onSignIn: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.practice) private var practice
    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    /// Everyone in it besides the lifter, in the order they were tapped.
    @State private var picked: [String]
    /// The first friend is in it until the lifter picks for themselves.
    @State private var hasOpened = false
    @State private var kind: Race.Kind
    @State private var dates = ChallengeDates()
    /// On walks and runs, whoever covers less in a usual week starts further along.
    @State private var headStart = false
    /// What it is played for, when it is for something.
    @State private var prize = ""
    @State private var week = FriendsWeek.empty
    @State private var sending = false
    @State private var refusal: String?
    @State private var inviting = false
    /// Friends whose lifts were read since the sheet opened.
    @State private var fresh: Set<String> = []
    /// Which lift, after Raise the bar is picked.
    @State private var pickingLift = false
    @Query private var pages: [FriendPageState]

    /// - Parameter onSignIn: opens sign-in from the Link; nil where the lifter already has an account.
    init(start: RaceStart, sync: SyncService, onSignIn: (() -> Void)? = nil) {
        self.sync = sync
        self.onSignIn = onSignIn
        _picked = State(initialValue: [start.friendID].compactMap { $0 })
        _kind = State(initialValue: start.kind)
    }

    private var tab: FriendsTabRecord { states.first?.tab ?? .empty }

    var body: some View {
        let friends = tab.people.filter { !$0.me }
        NavigationStack {
            page(friends)
                .navigationTitle("New challenge")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
                }
                .sheet(isPresented: $inviting) { AddFriendsSheet(sync: sync, onSignIn: onSignIn ?? {}) }
                .navigationDestination(isPresented: $pickingLift) {
                    RaceLiftPicker(
                        friends: names(friends), lifts: lifts, sending: sending, refusal: refusal
                    ) { lift, dates in send(lift: lift, on: dates) }
                }
        }
        .onChange(of: states.first?.version, initial: true) { _, _ in
            week = FriendsWeek(tab: tab, own: OwnWeek.read(in: context), monday: FriendsWeek.monday())
            if !hasOpened, picked.isEmpty { picked = tab.people.first { !$0.me }.map { [$0.athleteID] } ?? [] }
            hasOpened = hasOpened || !picked.isEmpty
        }
        // The lifts you all train, for Raise the bar's page.
        .task(id: picked) { await readLifts() }
        .onChange(of: kind) { was, now in
            dates = dates.changing(from: was, to: now)
            refusal = nil
        }
        .cue(.selection, trigger: kind)
        .cue(.selection, trigger: picked)
    }

    private func page(_ friends: [FriendRecord]) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: Space.s5) {
                    VStack(alignment: .leading, spacing: Space.s2) {
                        TitledSection("Who’s in?") {}.padding(.horizontal, Space.s4)
                        RaceFriendPicker(friends: friends, colors: week.colors, picked: $picked) { inviting = true }
                    }
                    RaceShelf(title: "Lifting", kinds: Race.Kind.lifting, sides: sides, picked: $kind)
                    RaceShelf(title: "Cardio", kinds: Race.Kind.cardio, sides: sides, picked: $kind)
                    RaceShelf(title: "Lifting or cardio", kinds: Race.Kind.either, sides: sides, picked: $kind)
                    if kind == .distance, !picked.isEmpty {
                        HeadStartCard(isOn: $headStart, people: people, days: dates.days).padding(.horizontal, Space.s4)
                    }
                    if kind != .lift { ChallengeDatesCard(dates: $dates).padding(.horizontal, Space.s4) }
                    PlayingForRow(prize: $prize).padding(.horizontal, Space.s4)
                    if let refusal {
                        Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.attention)
                    }
                }
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            // A section's title would show around the close button.
            .scrollEdgeEffectStyle(.hard, for: .top)
            .safeAreaBar(edge: .bottom) {
                PrimaryButton(sendTitle(friends), detail: nil) {
                    if kind == .lift { pickingLift = true } else { send(on: dates) }
                }
                .working(sending)
                .disabled(picked.isEmpty)
                .practiceRing(.sendRace)
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            }
            .practiceScroll(to: .race) { proxy.scrollTo(Race.Kind.distance) }
            .practiceSpot(.racePicked, when: kind == .distance)
        }
    }

    private func sendTitle(_ friends: [FriendRecord]) -> String {
        let who = names(friends)
        guard !who.isEmpty else { return String(localized: "Pick a friend") }
        return kind == .lift ? String(localized: "Pick a lift") : RaceText.challenge(who)
    }

    private func names(_ friends: [FriendRecord]) -> [String] {
        friends.filter { picked.contains($0.athleteID) }.map { FriendsText.firstName($0.displayName) }
    }

    /// The lifts everyone in it trains hard enough to be challenged on.
    private var lifts: [SharedLiftRecord] {
        Race.lifts(picked.map { id in pages.first { $0.id == id }?.page?.lifts ?? [] })
    }

    /// Reads the lifts of anyone just picked; those already on the phone show at once.
    private func readLifts() async {
        guard practice == nil else { return }
        for id in picked where !fresh.contains(id) {
            await sync.refreshFriend(id)
            guard !Task.isCancelled else { return }
            fresh.insert(id)
        }
    }

    /// Everyone in it, the lifter first.
    private var people: [FriendRecord] {
        tab.people.filter { $0.me || picked.contains($0.athleteID) }.sorted { $0.me && !$1.me }
    }

    private var sides: [Race.Side] {
        let starts = headStart ? RaceText.headStarts(people, days: dates.days) : [:]
        return people.map { person in
            var side = Race.Side(person.athleteID, name: person.displayName, me: person.me, week: week)
            side.headStart = starts[person.athleteID] ?? 0
            return side
        }
    }

    /// - Parameter lift: which lift; nil for the other kinds.
    private func send(lift: String? = nil, on dates: ChallengeDates) {
        guard !picked.isEmpty else { return }
        guard practice == nil else { return dismiss() }
        sending = true
        Task {
            let answer = await sync.startChallenge(
                ChallengeSpecRecord(
                    id: "chl_\(ULID.make())", kind: kind.challenge, friendIDs: picked, exerciseID: lift,
                    starts: .dates, startsOn: dates.startsOn, endsOn: dates.endsOn,
                    headStart: kind == .distance && headStart, playingFor: PlayingForRow.sent(prize)))
            sending = false
            refusal = RaceText.refusal(answer)
            if refusal == nil { dismiss() }
        }
    }
}
