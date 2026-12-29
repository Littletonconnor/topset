import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// A friend's friends, from the count on their page. Add asks someone to be friends, and they show up once they say
/// yes. The friends you share open their own pages.
struct TheirFriendsScreen: View {
    let friendID: String
    let sync: SyncService

    @Environment(\.modelContext) private var context
    @Query private var pages: [FriendPageState]
    @Query private var states: [FriendsState]
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    /// Whom to ask once the lifter has given their own name.
    @State private var asking: FriendOfFriendRecord?
    @State private var naming = false

    init(friendID: String, sync: SyncService) {
        self.friendID = friendID
        self.sync = sync
        _pages = Query(filter: #Predicate<FriendPageState> { $0.id == friendID })
    }

    var body: some View {
        let page = pages.first?.page
        let tab = states.first?.tab ?? .empty
        let list = TheirFriends(page?.friends ?? [], people: tab.people)
        let colors = FriendsWeek.colors(tab.people)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Space.s5) {
                if !list.others.isEmpty {
                    rows(list.others) { person in
                        TheirFriendRow(person: person) { ask(person) }
                    }
                }
                if !list.shared.isEmpty {
                    TitledSection("Your friends too") {
                        rows(list.shared) { SharedFriendRow(person: $0, color: colors[$0.athleteID]) }
                    }
                }
                if let toCome = page.flatMap(TheirFriends.toCome) {
                    Text(verbatim: toCome)
                        .font(.topsetCallout)
                        .foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, list.shared.isEmpty ? Space.s4 : 0)
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle(Text("\(page?.friend.firstName ?? "")’s friends"))
        .navigationBarTitleDisplayMode(.inline)
        .asksFirstName(
            isPresented: $naming,
            detail: String(localized: "\(FriendsText.firstName(asking?.displayName ?? "")) sees it when you ask.")
        ) { name in
            if let athlete = athletes.first { Profile(context: context).setName(name, for: athlete) }
        } then: {
            if let asking { send(asking) }
        }
        .task { await sync.refreshFriends(of: friendID) }
        .refreshable { await sync.refreshFriends(of: friendID) }
    }

    private func rows(
        _ people: [FriendOfFriendRecord], @ViewBuilder row: @escaping (FriendOfFriendRecord) -> some View
    ) -> some View {
        LazyVStack(spacing: 0) {
            ForEach(people) { person in
                if person.id != people.first?.id { Divider().padding(.leading, 68) }
                row(person)
            }
        }
        .cardSurface()
    }

    /// Whoever is asked reads who is asking, so a lifter with no name yet gives it first.
    private func ask(_ person: FriendOfFriendRecord) {
        if athletes.first?.isUnnamed == true {
            asking = person
            naming = true
        } else {
            send(person)
        }
    }

    private func send(_ person: FriendOfFriendRecord) {
        FriendsBook(context: context).ask(person.athleteID)
        sync.schedule()
    }
}
