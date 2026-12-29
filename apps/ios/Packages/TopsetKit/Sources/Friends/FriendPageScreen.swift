import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A friend's page: a rack with a kettlebell for each workout in three months, how many friends they have, the workouts
/// and lifts they did, then the two of you side by side. Opens from the last copy on the phone and reads a fresh one
/// behind it. The ⋯ menu holds Remove friend, Block and Report; Challenge starts one with them.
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
    /// The stored page and its rack, read when it changes: it holds three months of workouts.
    @State private var page: FriendPageRecord?
    @State private var rack: WorkoutRack?
    /// The lifter's own workouts in the same months.
    @State private var mine = 0
    /// The leaderboard has their trophies on shelves.
    @State private var hasShelf = false
    @State private var showsTrophies = false
    @Environment(\.skyTime) private var skyTime

    init(friendID: String, sync: SyncService) {
        self.friendID = friendID
        self.sync = sync
        _pages = Query(filter: #Predicate<FriendPageState> { $0.id == friendID })
    }

    private var tab: FriendsTabRecord { states.first?.tab ?? .empty }
    private var friend: FriendRecord? { page?.friend ?? tab.people.first { $0.athleteID == friendID } }
    private var me: FriendRecord? { tab.people.first { $0.me } }

    var body: some View {
        let light = TrailLight(at: skyTime ?? .now)
        SkyPage(title: friend?.displayName ?? "", light: light, spacing: Space.s5) { place in
            sky(place, light: light)
        } rest: {
            if let friend { content(friend) }
        }
        .navigationDestination(isPresented: $showsTrophies) {
            TrophyShelfScreen(personID: friendID, sync: sync).timed(as: .trophies)
        }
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
            hasShelf = Leaders(states.first)?.person(friendID) != nil
            week = FriendsWeek(tab: tab, own: OwnWeek.read(in: context), monday: FriendsWeek.monday())
            fillRack()
        }
        .onChange(of: pages.first?.updatedAt, initial: true) { _, _ in
            page = pages.first?.page
            fillRack()
        }
        .task { await sync.refreshFriend(friendID) }
        .refreshable { await sync.refreshFriend(friendID) }
    }

    private func fillRack() {
        let rack = { (days: [String], bests: [String]?) in
            WorkoutRack(days: days, bests: bests ?? [], color: week.colors[friendID] ?? .red)
        }
        self.rack = friend.map { rack($0.days, $0.bestDays) }
        mine = rack((me?.days ?? []) + week.own.days, nil).total
    }

    private func sky(_ place: SkyPlace, light: TrailLight) -> some View {
        let shelves = friend?.week == nil ? [] : rack?.shelves ?? []
        return SkyHeader(shelves.isEmpty ? .land : .rack(shelves), place: place, light: light) {
            VStack(alignment: .leading, spacing: Space.s2) {
                if let friend { header(friend, light: light) }
                if let rack, !shelves.isEmpty {
                    HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                        Text(rack.total, format: .number).numberStyle(.lg)
                        Text(rack.total == 1 ? "workout in 3 months" : "workouts in 3 months").font(.topsetTitle3)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
                } else if friend != nil {
                    Text("Keeps workouts private").font(.topsetBody)
                }
            }
        } ground: {
            if !shelves.isEmpty { RackCaption("A kettlebell for each workout. Gold had a new best.") }
        }
    }

    @ViewBuilder
    private func content(_ friend: FriendRecord) -> some View {
        if friend.week != nil {
            FriendWorkoutsSection(friendID: friendID, workouts: page?.workouts ?? [])
        }
        FriendLiftsSection(friend: friend, lifts: page?.trained ?? [])
        TitledSection("You and \(friend.firstName)") {
            YouAndFriend(
                me: side(me ?? friend, me: true), friend: side(friend, me: false), sharesDays: friend.week != nil,
                record: page?.record, months: rack.map { .init(mine: mine, theirs: $0.total) },
                together: RanWithText.together(page?.runsTogether))
        }
        if let trophies = page?.trophies, !trophies.isEmpty {
            TitledSection("Trophies") {
                if hasShelf { Button("See all") { showsTrophies = true }.accessibilityLabel("See all trophies") }
            } content: {
                TrophyStrip(trophies: trophies)
            }
        }
    }

}

extension FriendPageScreen {
    private func header(_ friend: FriendRecord, light: TrailLight) -> some View {
        HStack(spacing: Space.s3) {
            FriendFace(id: friend.athleteID, name: friend.displayName, size: 56, color: week.colors[friend.athleteID])
                .overlay { Circle().stroke(.white, lineWidth: 2.5) }
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: friend.displayName).font(.topsetTitle1).accessibilityAddTraits(.isHeader)
                if let count = page.flatMap(TheirFriends.howMany) {
                    NavigationLink(value: TheirFriendsRoute(friendID: friendID)) {
                        HStack(spacing: Space.s1) {
                            Text(verbatim: TheirFriends.count(count))
                            Chevron(on: light)
                        }
                        .font(.topsetCallout.weight(.semibold))
                        .monospacedDigit()
                        .frame(minHeight: HitTarget.min)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .padding(.vertical, -Space.s3)
                }
            }
        }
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
