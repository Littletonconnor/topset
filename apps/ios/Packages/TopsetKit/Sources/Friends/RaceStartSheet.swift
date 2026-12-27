import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Whom a challenge starts with: a friend already picked, or whoever comes first. With a kind, its page is open.
struct RaceStart: Identifiable {
    var friendID: String?
    var kind: Race.Kind?
    /// The lift it is on, when everyone in it trains it.
    var exerciseID: String?
    var id: String { "\(friendID ?? "") \(kind.map { "\($0)" } ?? "") \(exerciseID ?? "")" }
}

/// Start a challenge: the friends to tap, one or several, then every kind in a
/// picture. Tapping one opens how it goes, with the button that sends it.
struct RaceStartSheet: View {
    let sync: SyncService
    private let start: RaceStart
    let onSignIn: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.practice) private var practice
    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    @Query private var pages: [FriendPageState]
    /// Everyone in it besides the lifter, in the order they were tapped.
    @State private var picked: [String]
    /// The first friend is in it until the lifter picks for themselves.
    @State private var hasOpened = false
    @State private var week = FriendsWeek.empty
    @State private var inviting = false
    /// The kind whose page is open.
    @State private var opened: Race.Kind?
    /// Friends whose lifts were read since the sheet opened.
    @State private var fresh: Set<String> = []

    /// - Parameter onSignIn: opens sign-in from Invite; nil where the lifter already has an account.
    init(start: RaceStart, sync: SyncService, onSignIn: (() -> Void)? = nil) {
        self.sync = sync
        self.start = start
        self.onSignIn = onSignIn
        _picked = State(initialValue: [start.friendID].compactMap { $0 })
    }

    private var tab: FriendsTabRecord { states.first?.tab ?? .empty }

    var body: some View {
        NavigationStack {
            page
                .navigationTitle("New challenge")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
                }
                .sheet(isPresented: $inviting) { AddFriendsSheet(sync: sync, onSignIn: onSignIn ?? {}) }
                .navigationDestination(item: $opened) { kind in
                    RaceHowPage(
                        kind: kind, people: people, colors: week.colors, sides: sides, lifts: lifts,
                        wanted: start.exerciseID, sync: sync
                    ) { dismiss() }
                }
        }
        .onChange(of: states.first?.version, initial: true) { _, _ in
            week = FriendsWeek(tab: tab, own: OwnWeek.read(in: context), monday: FriendsWeek.monday())
            if !hasOpened, picked.isEmpty { picked = tab.people.first { !$0.me }.map { [$0.athleteID] } ?? [] }
            if !hasOpened, !picked.isEmpty { opened = start.kind }
            hasOpened = hasOpened || !picked.isEmpty
        }
        // The lifts you all train, for Raise the bar's page.
        .task(id: picked) { await readLifts() }
        .cue(.selection, trigger: picked)
    }

    private var page: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: Space.s5) {
                    who
                    RaceShelf(title: "Lifting", kinds: Race.Kind.lifting, sides: sides) { opened = $0 }
                        .id(Race.Kind.pushUps)
                    RaceShelf(title: "Cardio", kinds: Race.Kind.cardio, sides: sides) { opened = $0 }
                    RaceShelf(title: "Lifting or cardio", kinds: Race.Kind.either, sides: sides) { opened = $0 }
                }
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            // A section's title would show around the close button.
            .scrollEdgeEffectStyle(.hard, for: .top)
            .practiceScroll(to: .race) { proxy.scrollTo(Race.Kind.pushUps) }
        }
    }

    private var friends: [FriendRecord] { tab.people.filter { !$0.me } }

    private var who: some View {
        VStack(spacing: Space.s3) {
            RaceFriendPicker(friends: friends, colors: week.colors, picked: $picked) { inviting = true }
            Text(verbatim: RaceText.whoIsIn(people.filter { !$0.me }.map(\.firstName), of: friends.count))
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Space.s4)
        }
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

    /// Everyone in it, the lifter first and then as they were tapped.
    private var people: [FriendRecord] {
        tab.people.filter(\.me) + picked.compactMap { id in tab.people.first { $0.athleteID == id } }
    }

    private var sides: [Race.Side] {
        people.map { Race.Side($0.athleteID, name: $0.displayName, me: $0.me, week: week) }
    }
}

extension FriendRecord {
    var firstName: String { FriendsText.firstName(displayName) }
}
