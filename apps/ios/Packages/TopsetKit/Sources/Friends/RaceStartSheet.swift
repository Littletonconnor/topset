import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Whom a challenge starts with: a friend already picked, or whoever comes first. With a kind, its page is open.
struct RaceStart: Identifiable {
    var friendID: String?
    /// More friends in it from the start, as when several join together.
    var others: [String] = []
    var kind: Race.Kind?
    /// The lift it is on.
    var exerciseID: String?
    var id: String {
        ([friendID ?? ""] + others + [kind.map { "\($0)" } ?? "", exerciseID ?? ""]).joined(separator: " ")
    }
}

/// Start a challenge: the friends to tap, one or several, then two kinds from each
/// section, the lifter's own first, and the way to all of them. Tapping one opens
/// how it goes, with the button that sends it.
struct RaceStartSheet: View {
    let sync: SyncService
    private let start: RaceStart
    let onSignIn: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.practice) private var practice
    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    @Query private var pages: [FriendPageState]
    @Query(ExerciseStatsQuery.recent(limit: 40)) private var trained: [ExerciseStats]
    /// Everyone in it besides the lifter, in the order they were tapped.
    @State private var picked: [String]
    /// The first friend is in it until the lifter picks for themselves.
    @State private var hasOpened = false
    @State private var week = FriendsWeek.empty
    @State private var inviting = false
    @State private var path: [Page] = []
    /// What to offer first, from the challenges already played.
    @State private var picks = RacePicks(past: [])
    /// Friends whose lifts were read since the sheet opened.
    @State private var fresh: Set<String> = []

    /// What opens over the first page.
    private enum Page: Hashable {
        case all
        case how(Race.Kind)
    }

    /// - Parameter onSignIn: opens sign-in from Invite; nil where the lifter already has an account.
    init(start: RaceStart, sync: SyncService, onSignIn: (() -> Void)? = nil) {
        self.sync = sync
        self.start = start
        self.onSignIn = onSignIn
        _picked = State(initialValue: [start.friendID].compactMap { $0 } + start.others)
    }

    private var tab: FriendsTabRecord { states.first?.tab ?? .empty }

    var body: some View {
        NavigationStack(path: $path) {
            page
                .navigationTitle("New challenge")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
                }
                .sheet(isPresented: $inviting) { AddFriendsSheet(sync: sync, onSignIn: onSignIn ?? {}) }
                .navigationDestination(for: Page.self) { page in
                    switch page {
                    case .all: RaceAllPage(picks: picks, sides: sides) { path.append(.how($0)) }
                    case .how(let kind):
                        RaceHowPage(
                            kind: kind, people: people, colors: week.colors, sides: sides, lifts: lifts,
                            wanted: start.exerciseID, sync: sync
                        ) { dismiss() }
                    }
                }
        }
        .onChange(of: states.first?.version, initial: true) { _, _ in
            week = FriendsWeek(tab: tab, own: OwnWeek.read(in: context), monday: FriendsWeek.monday())
            if !hasOpened, picked.isEmpty { picked = tab.people.first { !$0.me }.map { [$0.athleteID] } ?? [] }
            // Practice taps First to 100 push-ups, so it always opens on the starters. Once open, nothing moves under a finger.
            if !hasOpened { picks = RacePicks(past: practice == nil ? states.first?.challenges.past ?? [] : []) }
            if !hasOpened, !picked.isEmpty, let kind = start.kind { path = [.how(kind)] }
            hasOpened = hasOpened || !picked.isEmpty
        }
        // The lifts you all train, for Raise the bar.
        .task(id: picked) { await readLifts() }
        .cue(.selection, trigger: picked)
    }

    private var page: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: Space.s5) {
                    who
                    ForEach(RaceGroup.allCases, id: \.self) { group in
                        RaceTiles(group: group, kinds: picks.first(group), sides: sides, line: picks.line) {
                            path.append(.how($0))
                        }
                        .id(group)
                    }
                    allRow
                }
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            // A section's title would show around the close button.
            .scrollEdgeEffectStyle(.hard, for: .top)
            .practiceScroll(to: .race) { proxy.scrollTo(RaceGroup.lifting) }
        }
    }

    private var allRow: some View {
        NavigationLink(value: Page.all) {
            HStack(spacing: Space.s2) {
                Text("All challenges").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                Text(verbatim: "\(Race.Kind.allCases.count)").font(.topsetBody).foregroundStyle(Palette.ink2)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .frame(minHeight: 52)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .cardSurface()
        .padding(.horizontal, Space.s4)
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

    /// The lifts it can be on, those everyone in it trains first.
    private var lifts: RaceLifts {
        RaceLifts(
            trained: trained.map(\.exerciseID),
            friends: people.filter { !$0.me }.map { friend in
                (friend.firstName, pages.first { $0.id == friend.athleteID }?.page)
            })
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
