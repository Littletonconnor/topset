import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A friend's page: how long you've been friends, the lifts you both log with each
/// level side by side, and their recent workouts with Cheer. Opens from the
/// last copy on the phone and reads a fresh one behind it. The ⋯ menu holds
/// Remove friend, Block and Report. Challenge starts a game with them, and
/// the header carries your record against them over a case of their trophies.
struct FriendPageScreen: View {
    let friendID: String
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var pages: [FriendPageState]
    @Query private var states: [FriendsState]
    @State private var asking: FriendAction?
    @State private var cheers = 0
    @State private var challenging = false

    init(friendID: String, sync: SyncService) {
        self.friendID = friendID
        self.sync = sync
        _pages = Query(filter: #Predicate<FriendPageState> { $0.id == friendID })
    }

    private var tab: FriendsTabRecord { states.first?.tab ?? .empty }
    private var page: FriendPageRecord? { pages.first?.page }
    private var friend: FriendRecord? { page?.friend ?? tab.people.first { $0.athleteID == friendID } }
    private var me: FriendRecord? { tab.people.first { $0.me } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                if let friend { header(friend) }
                if let friend, friend.athleteID != me?.athleteID {
                    CardButton("Challenge \(FriendsText.firstName(friend.displayName))", systemImage: "flag.2.crossed")
                    {
                        challenging = true
                    }
                }
                if let page {
                    TrophyCase(trophies: page.trophies ?? [])
                    FriendLiftsSection(lifts: page.lifts, name: FriendsText.firstName(page.friend.displayName))
                    if !page.workouts.isEmpty {
                        VStack(alignment: .leading, spacing: Space.s3) {
                            SectionLabel("Workouts")
                            ForEach(page.workouts) { workout in
                                FriendWorkoutCard(workout: workout, meID: me?.athleteID) { cheer(workout) }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        // The face sits above the name, so the name leaves later than on other pages.
        .titleOnScroll(friend?.displayName ?? "", after: 104)
        .background(Palette.bg)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                MoreMenu {
                    Button("Remove friend", systemImage: "person.badge.minus") { asking = .remove }
                    Button("Block", systemImage: "hand.raised") { asking = .block }
                    Button("Report", systemImage: "flag") { asking = .report }
                }
            }
        }
        .modifier(
            FriendActionDialogs(asking: $asking, name: friend?.displayName ?? "") { action, reason in
                act(action, reason: reason)
            }
        )
        .sheet(isPresented: $challenging) {
            if let friend {
                ChallengeStartSheet(
                    start: ChallengeStart(friend: friend, lifts: page?.lifts.map(\.exerciseID) ?? []), tab: tab,
                    sync: sync)
            }
        }
        .task { await sync.refreshFriend(friendID) }
        .refreshable { await sync.refreshFriend(friendID) }
        .cue(.lightTap, trigger: cheers)
    }

    private func header(_ friend: FriendRecord) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            FriendFace(id: friend.athleteID, name: friend.displayName, size: 64)
            Text(verbatim: friend.displayName)
                .font(.topsetTitle1)
                .foregroundStyle(Palette.ink)
            let lines = [
                FriendsText.since(friend.friendsSince),
                ChallengeText.record(page?.record, name: FriendsText.firstName(friend.displayName)),
                RanWithText.together(page?.runsTogether),
            ].compactMap { $0 }
            if !lines.isEmpty {
                Text(verbatim: lines.joined(separator: " · "))
                    .font(.topsetCallout)
                    .foregroundStyle(Palette.ink2)
            }
        }
        .padding(.top, Space.s2)
        .accessibilityElement(children: .combine)
    }

    private func cheer(_ workout: FriendWorkoutRecord) {
        guard let me else { return }
        if !workout.cheered { cheers += 1 }
        FriendsBook(context: context).toggleCheer(
            workout, me: CheererRecord(athleteID: me.athleteID, displayName: me.displayName))
        sync.schedule()
    }

    private func act(_ action: FriendAction, reason: FriendReportRecord.Reason?) {
        let book = FriendsBook(context: context)
        switch action {
        case .remove: book.remove(friendID)
        case .block: book.block(friendID)
        case .report: book.report(friendID, reason: reason ?? .other)
        }
        sync.schedule()
        dismiss()
    }
}
