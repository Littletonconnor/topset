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

/// Start a challenge on one screen: tap a face, tap what it is on, lifting
/// or cardio, send. Each picture shows where the two of you stand now, which is where one over this
/// week begins. One lift asks which on a second page.
struct RaceStartSheet: View {
    let sync: SyncService
    let onSignIn: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.practice) private var practice
    @Environment(\.modelContext) private var context
    @Query private var states: [FriendsState]
    @State private var friendID: String?
    @State private var kind: Race.Kind
    @State private var starts: ChallengeSpecRecord.Starts = .thisWeek
    @State private var week = FriendsWeek.empty
    @State private var sending = false
    @State private var refusal: String?
    @State private var inviting = false
    /// Which lift, after One lift is picked.
    @State private var pickingLift = false
    @Query private var pages: [FriendPageState]

    /// - Parameter onSignIn: opens sign-in from the Link; nil where the lifter already has an account.
    init(start: RaceStart, sync: SyncService, onSignIn: (() -> Void)? = nil) {
        self.sync = sync
        self.onSignIn = onSignIn
        _friendID = State(initialValue: start.friendID)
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
                        friend: name(friends) ?? "", lifts: lifts, sending: sending, refusal: refusal
                    ) { lift, weeks in send(lift: lift, weeks: weeks) }
                }
        }
        .onChange(of: states.first?.version, initial: true) { _, _ in
            week = FriendsWeek(tab: tab, own: OwnWeek.read(in: context), monday: FriendsWeek.monday())
            friendID = friendID ?? tab.people.first { !$0.me }?.athleteID
        }
        // The lifts you both train, for One lift's picture and its page.
        .task(id: friendID) {
            if practice == nil, let friendID { await sync.refreshFriend(friendID) }
        }
        .cue(.selection, trigger: kind)
        .cue(.selection, trigger: friendID)
    }

    private func page(_ friends: [FriendRecord]) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: Space.s5) {
                    RaceFriendPicker(friends: friends, colors: week.colors, picked: $friendID) { inviting = true }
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
            .safeAreaBar(edge: .bottom) {
                PrimaryButton(sendTitle(friends), detail: nil) {
                    if kind == .lift { pickingLift = true } else { send() }
                }
                .working(sending)
                .disabled(friendID == nil)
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
            RaceChoice(kind: option, sides: sides, picked: kind == option) {
                Motion.animate(.tap) { kind = option }
                refusal = nil
            }
        }
    }

    private func sendTitle(_ friends: [FriendRecord]) -> String {
        guard let name = name(friends) else { return String(localized: "Pick a friend") }
        return kind == .lift ? String(localized: "Pick a lift") : String(localized: "Challenge \(name)")
    }

    private func name(_ friends: [FriendRecord]) -> String? {
        friends.first { $0.athleteID == friendID }.map { FriendsText.firstName($0.displayName) }
    }

    /// The lifts both train hard enough to challenge each other on.
    private var lifts: [SharedLiftRecord] {
        (pages.first { $0.id == friendID }?.page?.lifts ?? []).filter(\.canRace)
    }

    private var sides: [Race.Side] {
        tab.people.filter { $0.me || $0.athleteID == friendID }.sorted { $0.me && !$1.me }.map { person in
            var side = Race.Side(person.athleteID, name: person.displayName, me: person.me, week: week)
            // Their last 12 weeks on a lift they share, as One lift would draw it.
            let lift = lifts.first
            let gain = max(0, (person.me ? lift?.myGainPct : lift?.theirGainPct) ?? 0)
            side.gains = gain > 0 ? [.start, .init(along: 0.85, gain: gain)] : [.start]
            return side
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
        guard let friendID else { return }
        guard practice == nil else { return dismiss() }
        sending = true
        Task {
            let answer = await sync.startChallenge(
                ChallengeSpecRecord(
                    id: "chl_\(ULID.make())", kind: kind.challenge, friendIDs: [friendID], exerciseID: lift,
                    weeks: weeks,
                    starts: lift == nil ? starts : .now))
            sending = false
            refusal = RaceText.refusal(answer)
            if refusal == nil { dismiss() }
        }
    }
}
