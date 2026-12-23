import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Whom a race starts with: a friend already picked, or whoever comes first.
struct RaceStart: Identifiable {
    var friendID: String?
    var kind: Race.Kind = .workouts
    var id: String { friendID ?? "" }
}

/// Start a race on one screen: tap a face, tap what you race on, send. Each
/// picture shows where the two of you stand this week, which is where a race
/// over this week begins.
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
                .navigationTitle("New race")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
                }
                .sheet(isPresented: $inviting) { AddFriendsSheet(sync: sync, onSignIn: onSignIn ?? {}) }
        }
        .onChange(of: states.first?.version, initial: true) { _, _ in
            week = FriendsWeek(tab: tab, own: OwnWeek.read(in: context), monday: FriendsWeek.monday())
            friendID = friendID ?? tab.people.first { !$0.me }?.athleteID
        }
        .cue(.selection, trigger: kind)
        .cue(.selection, trigger: friendID)
    }

    private func page(_ friends: [FriendRecord]) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: Space.s4) {
                    RaceFriendPicker(friends: friends, colors: week.colors, picked: $friendID) { inviting = true }
                    ForEach(Race.Kind.allCases, id: \.self) { option in
                        RaceChoice(kind: option, sides: sides, picked: kind == option) {
                            Motion.animate(.tap) { kind = option }
                        }
                    }
                    when
                    if let refusal {
                        Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.attention)
                    }
                }
                .padding(.bottom, Space.s6)
            }
            .background(Palette.bg)
            .safeAreaBar(edge: .bottom) {
                PrimaryButton(sendTitle(friends), detail: nil, action: send)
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

    private func sendTitle(_ friends: [FriendRecord]) -> String {
        let name = friends.first { $0.athleteID == friendID }.map { FriendsText.firstName($0.displayName) }
        return name.map { String(localized: "Race \($0)") } ?? String(localized: "Pick a friend")
    }

    private var sides: [Race.Side] {
        tab.people.filter { $0.me || $0.athleteID == friendID }.sorted { $0.me && !$1.me }.map { person in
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

    private func send() {
        guard let friendID else { return }
        guard practice == nil else { return dismiss() }
        sending = true
        Task {
            let answer = await sync.startChallenge(
                ChallengeSpecRecord(
                    id: "chl_\(ULID.make())", kind: kind.challenge, friendIDs: [friendID], starts: starts))
            sending = false
            refusal = RaceText.refusal(answer)
            if refusal == nil { dismiss() }
        }
    }
}
