import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A friend's page: a rack with a kettlebell on each day they trained in four weeks, how many friends they have, the
/// workouts and lifts they did, then what the two of you did together. Opens from the last copy on the phone and reads a fresh one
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
    /// The stored page and its rack, read when it changes.
    @State private var page: FriendPageRecord?
    @State private var weeks: FriendWeeks?
    /// This phone has a challenge the two of you finished.
    @State private var hasPast = false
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
            hasPast = states.first?.challenges.past.contains { $0.isBetween(friendID) } ?? false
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
        weeks = friend.flatMap { FriendWeeks(days: $0.days, color: week.colors[friendID] ?? .red) }
    }

    private func sky(_ place: SkyPlace, light: TrailLight) -> some View {
        let weeks = friend?.week == nil ? nil : weeks
        return SkyHeader(weeks.map { .dayRack($0.rack) } ?? .land, place: place, light: light) {
            VStack(alignment: .leading, spacing: Space.s2) {
                if let friend { header(friend, light: light) }
                if let weeks {
                    headline(weeks)
                } else if let friend {
                    Text(friend.week == nil ? "Keeps workouts private" : "No workouts in 3 months").font(.topsetBody)
                }
            }
        } ground: {
            EmptyView()
        }
    }

    /// "16 workouts in 4 weeks", or when they last trained.
    @ViewBuilder
    private func headline(_ weeks: FriendWeeks) -> some View {
        if let last = weeks.awaySince {
            Text("Last trained \(last)").font(.topsetLargeTitle).fixedSize(horizontal: false, vertical: true)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
                Text(weeks.total, format: .number).numberStyle(.lg)
                Text(weeks.total == 1 ? "workout in 4 weeks" : "workouts in 4 weeks").font(.topsetTitle3)
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder
    private func content(_ friend: FriendRecord) -> some View {
        if friend.week != nil {
            FriendWorkoutsSection(friendID: friendID, workouts: page?.workouts ?? [])
        }
        FriendLiftsSection(friend: friend, lifts: page?.trained ?? [])
        YouAndFriend(friend: friend, record: page?.record, runs: page?.runsTogether, hasPast: hasPast)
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
