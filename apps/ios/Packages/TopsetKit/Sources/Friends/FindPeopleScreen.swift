import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// You › Find people: how many lifters use Topset, on a full-width sky, over everyone by name with Add. A name is all
/// there is to see until they say yes. It draws the phone's last copy at once and reads the latest behind it.
public struct FindPeopleScreen: View {
    private let sync: SyncService

    @Environment(\.modelContext) private var context
    @Environment(\.skyTime) private var skyTime
    @Query private var states: [FriendsState]
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    /// The list, read from the phone only when it changes.
    @State private var all: FindPeopleRecord?
    /// Who the search finds, worked out as it is typed.
    @State private var found: [FindPeopleRecord.Person] = []
    @State private var query = ""
    @State private var isSearching = false
    /// Whom to ask once the lifter has given their own name.
    @State private var asking: FindPeopleRecord.Person?
    @State private var naming = false
    @State private var reporting: FindPeopleRecord.Person?

    public init(sync: SyncService) { self.sync = sync }

    public var body: some View {
        Group {
            if isSearching || !query.isEmpty { search } else { page }
        }
        .onChange(of: states.first?.version, initial: true) {
            all = states.first?.people
            found = FindPeopleText.matches(all?.people ?? [], query)
        }
        .onChange(of: query) { _, typed in found = FindPeopleText.matches(all?.people ?? [], typed) }
        .asksFirstName(
            isPresented: $naming,
            detail: String(localized: "\(FriendsText.firstName(asking?.name ?? "")) sees it when you ask.")
        ) { name in
            if let athlete = athletes.first { Profile(context: context).setName(name, for: athlete) }
        } then: {
            if let asking { send(asking) }
        }
        .confirmationDialog(
            Text("Report \(reporting?.name ?? "")"), isPresented: isReporting, titleVisibility: .visible,
            presenting: reporting
        ) { person in
            Button("Report name", role: .destructive) { report(person) }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("Topset’s developer reads every report. They’re hidden from you and aren’t told.")
        }
        .task {
            await sync.refreshPeople()
            // For Share your link, when a search finds nobody.
            if states.first?.link == nil { await sync.loadFriendLink() }
        }
    }

    private var page: some View {
        let light = TrailLight(at: skyTime ?? .now)
        return SkyPage(title: String(localized: "Find people"), light: light) { place in
            SkyHeader(.lifter("dumbbell-curl"), place: place, light: light, isBeside: true) {
            } ground: {
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: FindPeopleText.lifters(all?.lifters)).font(.topsetLargeTitle).monospacedDigit()
                    if all != nil { Text("on Topset") }
                }
                .padding(.horizontal, Space.s5)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
            }
        } rest: {
            SearchButton("Search names") { isSearching = true }
            if let all {
                if !all.people.isEmpty { rows(all.people) }
                if let toCome = FindPeopleText.toCome(all) {
                    Text(verbatim: toCome)
                        .font(.topsetCallout)
                        .foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    /// The system's own search, over who it finds.
    private var search: some View {
        ScrollView {
            Group {
                if !found.isEmpty {
                    rows(found)
                } else if !query.isEmpty {
                    nobody
                }
            }
            .padding(Space.s4)
        }
        .scrollDismissesKeyboard(.immediately)
        .background(Palette.bg)
        .navigationTitle("Find people")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, isPresented: $isSearching, prompt: "Search names")
    }

    /// Nobody by that name: the link finds them wherever they are.
    private var nobody: some View {
        VStack(spacing: Space.s2) {
            Text(verbatim: FindPeopleText.nobody(query)).font(.topsetHeadline).foregroundStyle(Palette.ink)
            Text("Send them your link. They’re added when they tap it.")
                .font(.topsetCallout)
                .foregroundStyle(Palette.ink2)
            if let link = states.first?.link {
                PrimaryShareLink("Share your link", item: link.url).padding(.top, Space.s2)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(Space.s4)
        .cardSurface()
    }

    private func rows(_ people: [FindPeopleRecord.Person]) -> some View {
        LazyVStack(spacing: 0) {
            ForEach(people) { person in
                if person.id != people.first?.id { Divider().padding(.leading, 68) }
                FoundPersonRow(person: person) {
                    ask(person)
                } onHide: {
                    FriendsBook(context: context).block(person.athleteID)
                    sync.schedule()
                } onReport: {
                    reporting = person
                }
            }
        }
        .cardSurface()
    }

    private var isReporting: Binding<Bool> {
        Binding(get: { reporting != nil }, set: { if !$0 { reporting = nil } })
    }

    /// Whoever is asked reads who is asking, so a lifter with no name yet gives it first.
    private func ask(_ person: FindPeopleRecord.Person) {
        if athletes.first?.isUnnamed == true {
            asking = person
            naming = true
        } else {
            send(person)
        }
    }

    private func send(_ person: FindPeopleRecord.Person) {
        FriendsBook(context: context).ask(person.athleteID)
        sync.schedule()
    }

    private func report(_ person: FindPeopleRecord.Person) {
        FriendsBook(context: context).report(person.athleteID, reason: .name)
        sync.schedule()
    }
}
