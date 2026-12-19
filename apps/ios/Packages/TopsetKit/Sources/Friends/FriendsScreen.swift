import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The Friends tab, shown once the lifter has a friend: this week's days for
/// everyone, strength levels on the lifts friends share, and the latest
/// workouts with Cheer. It reads the phone's copy, so it opens at once;
/// sync keeps it fresh and pulling down reads it now.
public struct FriendsScreen: View {
    let sync: SyncService
    private let onSignIn: () -> Void

    @Environment(\.modelContext) var context
    @Query private var states: [FriendsState]
    @Query private var athletes: [Athlete]
    @State private var adding = false
    @State private var cheers = 0
    @State var accepting: String?
    @State var rematching: Rematch?
    @State var refusal: String?

    /// - Parameters:
    ///   - sync: reads the tab when pulled down, and a friend's page when opened.
    ///   - onSignIn: opens sign-in, for adding friends without an account.
    public init(sync: SyncService, onSignIn: @escaping () -> Void) {
        self.sync = sync
        self.onSignIn = onSignIn
    }

    public var body: some View {
        NavigationStack {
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
            .navigationDestination(for: FriendPageRoute.self) { route in
                FriendPageScreen(friendID: route.friendID, sync: sync)
            }
            .navigationDestination(for: ChallengeRoute.self) { route in
                ChallengeScreen(challengeID: route.challengeID, sync: sync)
            }
            .navigationDestination(for: PastChallengesRoute.self) { _ in PastChallengesScreen() }
            .sheet(isPresented: $adding) { AddFriendsSheet(sync: sync, onSignIn: onSignIn) }
            .sheet(item: $rematching) { rematch in
                ChallengeSheet(
                    friend: rematch.friend, friends: states.first?.tab.people ?? [],
                    lifts: rematch.spec.exerciseID.map { [$0] } ?? [], sync: sync, rematch: rematch.spec)
            }
            .alert(
                "This challenge can't start",
                isPresented: Binding(get: { refusal != nil }, set: { if !$0 { refusal = nil } })
            ) {
                Button("OK") { refusal = nil }
            } message: {
                Text(verbatim: refusal ?? "")
            }
            .cue(.lightTap, trigger: cheers)
        }
    }

    @ViewBuilder
    private func content(_ tab: FriendsTabRecord) -> some View {
        let me = tab.people.first { $0.me }
        if tab.people.allSatisfy(\.me) {
            EmptyCard(
                systemImage: "person.2", title: "Add a friend",
                message: "Share your link. Once a friend adds you, you’ll see each other’s week and new bests here."
            ) {
                CardButton("Add friends", systemImage: "person.badge.plus") { adding = true }
            }
        } else {
            challengesTop(states.first, tab: tab)
            FriendsWeekSection(people: tab.people)
            if !tab.strength.isEmpty { FriendsStrengthSection(boards: tab.strength, sex: athletes.first?.sex) }
            if !tab.latest.isEmpty {
                VStack(alignment: .leading, spacing: Space.s3) {
                    SectionLabel("Latest")
                    ForEach(tab.latest) { workout in
                        FriendWorkoutCard(workout: workout, meID: me?.athleteID) { cheer(workout, me: me) }
                    }
                }
            }
            pastLink(states.first?.challenges ?? .empty)
        }
    }

    private func cheer(_ workout: FriendWorkoutRecord, me: FriendRecord?) {
        guard let me else { return }
        if !workout.cheered { cheers += 1 }
        FriendsBook(context: context).toggleCheer(
            workout, me: CheererRecord(athleteID: me.athleteID, displayName: me.displayName))
        sync.schedule()
    }
}

/// A friend's page, pushed from a row on the tab.
struct FriendPageRoute: Hashable {
    let friendID: String
}
