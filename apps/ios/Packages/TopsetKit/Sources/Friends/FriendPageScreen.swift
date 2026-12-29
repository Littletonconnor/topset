import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A friend's page: how many friends they have, their last three months over yours, the lifts and workouts they did,
/// then you and them side by side. Opens from the last copy on the phone and reads a fresh one behind it. The ⋯ menu holds Remove friend,
/// Block and Report; Challenge starts one with them.
struct FriendPageScreen: View {
    let friendID: String
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var pages: [FriendPageState]
    @Query private var states: [FriendsState]
    @State private var asking: FriendAction?
    @State private var racing = false
    @State private var week = FriendsWeek.empty
    /// The stored page and what its dots draw, read when it changes: it holds three months of workouts.
    @State private var page: FriendPageRecord?
    @State private var months: FriendMonthsCard.Weeks?

    init(friendID: String, sync: SyncService) {
        self.friendID = friendID
        self.sync = sync
        _pages = Query(filter: #Predicate<FriendPageState> { $0.id == friendID })
    }

    private var tab: FriendsTabRecord { states.first?.tab ?? .empty }
    private var friend: FriendRecord? { page?.friend ?? tab.people.first { $0.athleteID == friendID } }
    private var me: FriendRecord? { tab.people.first { $0.me } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                if let friend {
                    header(friend)
                    if friend.week != nil {
                        if let months {
                            FriendMonthsCard(
                                name: friend.firstName, color: week.colors[friendID] ?? .red, weeks: months)
                        }
                    }
                    FriendLiftsSection(friend: friend, lifts: page?.trained ?? [])
                    if friend.week != nil {
                        FriendWorkoutsSection(friendID: friendID, workouts: page?.workouts ?? [])
                    }
                    YouAndFriend(
                        me: side(me ?? friend, me: true), friend: side(friend, me: false),
                        sharesDays: friend.week != nil, record: page?.record,
                        lines: [FriendsText.since(friend.friendsSince), RanWithText.together(page?.runsTogether)]
                            .compactMap { $0 })
                    TrophyCase(trophies: page?.trophies ?? [])
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .titleOnScroll(friend?.displayName ?? "", after: 96)
        .safeAreaBar(edge: .bottom) {
            if let friend, friend.athleteID != me?.athleteID {
                PrimaryButton(
                    String(localized: "Challenge \(FriendsText.firstName(friend.displayName))"), detail: nil
                ) { racing = true }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
            }
        }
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
            week = FriendsWeek(tab: tab, own: OwnWeek.read(in: context), monday: FriendsWeek.monday())
            countWeeks()
        }
        .onChange(of: pages.first?.updatedAt, initial: true) { _, _ in
            page = pages.first?.page
            countWeeks()
        }
        .task { await sync.refreshFriend(friendID) }
        .refreshable { await sync.refreshFriend(friendID) }
    }

    private func countWeeks() {
        months = FriendMonthsCard.Weeks(
            theirs: friend?.days ?? [], mine: (me?.days ?? []) + week.own.days, monday: FriendsWeek.monday())
    }

    private func header(_ friend: FriendRecord) -> some View {
        VStack(spacing: 0) {
            title(friend)
            if let count = page.flatMap(TheirFriends.howMany) {
                NavigationLink(value: TheirFriendsRoute(friendID: friendID)) {
                    HStack(spacing: Space.s1) {
                        Text(verbatim: TheirFriends.count(count))
                        Image(systemName: "chevron.right").imageScale(.small).accessibilityHidden(true)
                    }
                    .font(.topsetCallout.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.tint)
                    .frame(minHeight: HitTarget.min)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .padding(.top, -Space.s2)
                .padding(.bottom, -Space.s3)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func title(_ friend: FriendRecord) -> some View {
        VStack(spacing: Space.s1) {
            FriendFace(id: friend.athleteID, name: friend.displayName, size: 72, color: week.colors[friend.athleteID])
            Text(verbatim: friend.displayName)
                .font(.topsetTitle1)
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func side(_ person: FriendRecord, me: Bool) -> Race.Side {
        Race.Side(person.athleteID, name: person.displayName, me: me, week: week)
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
