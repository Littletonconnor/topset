import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A friend's page: them on their last lift, their week on their own bar, the
/// lifts you both log on a hill of levels, and their recent workouts with Cheer. Opens from the
/// last copy on the phone and reads a fresh one behind it. The ⋯ menu holds
/// Remove friend, Block and Report. Race starts one with them, and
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
    @State private var racing = false
    @State private var week = FriendsWeek.empty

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
                if let friend, friend.week != nil {
                    FriendWeekCard(side: Race.Side(friend.athleteID, name: friend.displayName, me: false, week: week))
                }
                if let friend, friend.athleteID != me?.athleteID {
                    CardButton("Race \(FriendsText.firstName(friend.displayName))", systemImage: "flag.checkered") {
                        racing = true
                    }
                }
                if let page {
                    FriendLiftsSection(
                        lifts: page.lifts, friend: person(page.friend),
                        me: StrengthHill.Person(
                            id: me?.id ?? "me", name: me?.displayName ?? "", level: nil, color: .blue))
                    TrophyCase(trophies: page.trophies ?? [])
                    if !page.workouts.isEmpty {
                        VStack(alignment: .leading, spacing: Space.s3) {
                            SectionLabel("Workouts")
                            ForEach(page.workouts) { workout in
                                FriendWorkoutCard(
                                    workout: workout, meID: me?.athleteID, color: week.colors[friendID]
                                ) { cheer(workout) }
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
        .sheet(isPresented: $racing) {
            RaceStartSheet(start: RaceStart(friendID: friendID), sync: sync)
        }
        .onChange(of: states.first?.version, initial: true) { _, _ in
            week = FriendsWeek(tab: tab, own: OwnWeek(), monday: FriendsWeek.monday())
        }
        .task { await sync.refreshFriend(friendID) }
        .refreshable { await sync.refreshFriend(friendID) }
        .cue(.lightTap, trigger: cheers)
    }

    private func header(_ friend: FriendRecord) -> some View {
        FriendPageHeader(
            friend: friend,
            lines: [
                FriendsText.since(friend.friendsSince),
                ChallengeText.record(page?.record, name: FriendsText.firstName(friend.displayName)),
                RanWithText.together(page?.runsTogether),
            ].compactMap { $0 }, exerciseID: FriendScene.exerciseID(page?.workouts.first), color: week.colors[friendID])
    }

    private func person(_ friend: FriendRecord) -> StrengthHill.Person {
        StrengthHill.Person(id: friend.id, name: friend.displayName, level: nil, color: week.colors[friend.id])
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
