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
/// or cardio, send. Each picture shows where everyone picked stands now, which is where one over this
/// week begins. One lift starts everyone at zero, and asks which on a second page.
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
    @State private var starts: ChallengeSpecRecord.Starts = .thisWeek
    @State private var week = FriendsWeek.empty
    @State private var sending = false
    @State private var refusal: String?
    @State private var inviting = false
    /// Friends whose lifts were read since the sheet opened.
    @State private var fresh: Set<String> = []
    /// Which lift, after One lift is picked.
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
                    ) { lift, weeks in send(lift: lift, weeks: weeks) }
                }
        }
        .onChange(of: states.first?.version, initial: true) { _, _ in
            week = FriendsWeek(tab: tab, own: OwnWeek.read(in: context), monday: FriendsWeek.monday())
            if !hasOpened, picked.isEmpty { picked = tab.people.first { !$0.me }.map { [$0.athleteID] } ?? [] }
            hasOpened = hasOpened || !picked.isEmpty
        }
        // The lifts you all train, for One lift's picture and its page.
        .task(id: picked) { await readLifts() }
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
                    TitledSection("Lifting") { choices(Race.Kind.lifting) }.padding(.horizontal, Space.s4)
                    TitledSection("Cardio") { choices(Race.Kind.cardio) }.padding(.horizontal, Space.s4)
                    if kind != .lift { when }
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
                    if kind == .lift { pickingLift = true } else { send() }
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

    private func choices(_ kinds: [Race.Kind]) -> some View {
        ForEach(kinds, id: \.self) { option in
            RaceChoice(kind: option, sides: sides, exerciseID: lifts.first?.exerciseID, picked: kind == option) {
                Motion.animate(.tap) { kind = option }
                refusal = nil
            }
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

    private var sides: [Race.Side] {
        tab.people.filter { $0.me || picked.contains($0.athleteID) }.sorted { $0.me && !$1.me }.map { person in
            Race.Side(person.athleteID, name: person.displayName, me: person.me, week: week)
        }
    }

    private var when: some View {
        Card {
            SideBySide {
                Text("When").font(.topsetBody).foregroundStyle(Palette.ink)
            } trailing: {
                Picker("When", selection: $starts) {
                    Text("This week").tag(ChallengeSpecRecord.Starts.thisWeek)
                    Text("Next week").tag(ChallengeSpecRecord.Starts.monday)
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }
        }
        .padding(.horizontal, Space.s4)
    }

    /// - Parameter lift: which lift, for how many weeks; nil for the kinds that run to Sunday.
    private func send(lift: String? = nil, weeks: Int? = nil) {
        guard !picked.isEmpty else { return }
        guard practice == nil else { return dismiss() }
        sending = true
        Task {
            let answer = await sync.startChallenge(
                ChallengeSpecRecord(
                    id: "chl_\(ULID.make())", kind: kind.challenge, friendIDs: picked, exerciseID: lift,
                    weeks: weeks,
                    starts: lift == nil ? starts : .now))
            sending = false
            refusal = RaceText.refusal(answer)
            if refusal == nil { dismiss() }
        }
    }
}
