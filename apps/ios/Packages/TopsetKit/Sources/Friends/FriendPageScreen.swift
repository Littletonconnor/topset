import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A friend's page: you and them side by side, this week and every challenge
/// between you, then the lifts you both do. Opens from the last copy on the
/// phone and reads a fresh one behind it. The ⋯ menu holds Remove friend,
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
                if let friend {
                    YouAndFriend(
                        me: side(me ?? friend, me: true), friend: side(friend, me: false),
                        sharesDays: friend.week != nil, record: page?.record,
                        lines: [FriendsText.since(friend.friendsSince), RanWithText.together(page?.runsTogether)]
                            .compactMap { $0 })
                    if let page {
                        SharedLiftsCard(lifts: page.lifts, friend: FriendsText.firstName(friend.displayName))
                        TrophyCase(trophies: page.trophies ?? [])
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle(friend?.displayName ?? "")
        .navigationBarTitleDisplayMode(.inline)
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
        }
        .task { await sync.refreshFriend(friendID) }
        .refreshable { await sync.refreshFriend(friendID) }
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
