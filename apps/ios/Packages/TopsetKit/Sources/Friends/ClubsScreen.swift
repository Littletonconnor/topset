import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Running clubs: invites that need an answer on top, then the lifter's clubs
/// (at most 3), each a card with the month against its goal and their own
/// part. New club starts one with friends; at 3 clubs it goes away and an
/// invite says why it can't be accepted yet. A club opens its own page.
struct ClubsScreen: View {
    let sync: SyncService

    @Query private var states: [FriendsState]
    @State private var making = false

    private var clubs: ClubsRecord { states.first?.clubs ?? .empty }
    private var invites: [ClubRecord] { clubs.clubs.filter { $0.state == .invited } }
    private var joined: [ClubRecord] { clubs.clubs.filter { $0.state == .joined } }
    private var friends: [FriendRecord] { states.first?.tab.people.filter { !$0.me } ?? [] }
    private var atLimit: Bool { joined.count >= ClubText.clubsMax }
    private var today: String { LocalDate.string(for: .now) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                if !invites.isEmpty {
                    VStack(alignment: .leading, spacing: Space.s3) {
                        SectionLabel("Needs you")
                        ForEach(invites) { club in
                            ClubInviteCard(club: club, atLimit: atLimit, sync: sync)
                        }
                    }
                }
                if joined.isEmpty {
                    first
                } else {
                    VStack(alignment: .leading, spacing: Space.s3) {
                        HStack {
                            SectionLabel("Your clubs")
                            Spacer()
                            Text(verbatim: "\(joined.count) of \(ClubText.clubsMax)")
                                .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                        }
                        ForEach(joined) { club in
                            NavigationLink(value: ClubRoute(clubID: club.id)) {
                                ClubCard(club: club, today: today)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("Running clubs")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !atLimit && !friends.isEmpty && !joined.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    Button("New club", systemImage: "plus") { making = true }
                }
            }
        }
        .refreshable { await sync.syncNow() }
        .sheet(isPresented: $making) {
            NewClubSheet(friends: friends, sync: sync)
        }
    }

    /// Before the first club: what a club is, and New club (or a friend first).
    private var first: some View {
        EmptyCard(
            systemImage: "figure.run", title: "Run as a club",
            message: friends.isEmpty
                ? "A club runs a monthly miles goal with friends. Add a friend first, then make one."
                : "Pick a name and invite friends. Each month you share one distance goal; nobody is ranked."
        ) {
            if friends.isEmpty {
                NavigationLink(value: FriendsListRoute()) {
                    Label("Add a friend first", systemImage: "person.badge.plus")
                }
            } else {
                CardButton("New club", systemImage: "plus") { making = true }
            }
        }
    }
}

/// An invite waiting on the lifter: who sent it, who's in, and Accept or Not
/// now. At 3 clubs, Accept gives way to the reason; Not now still works.
struct ClubInviteCard: View {
    let club: ClubRecord
    let atLimit: Bool
    let sync: SyncService

    @State private var answering = false
    @State private var refusal: String?

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                NavigationLink(value: ClubRoute(clubID: club.id)) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: club.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                            Text(
                                verbatim:
                                    "\(ClubText.invite(club)) · \(ClubText.people(club)) · \(ClubText.month(club))"
                            )
                            .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                        }
                        Spacer(minLength: Space.s2)
                        Chevron()
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                if atLimit {
                    Text("You're in 3 clubs. Leave one to accept; the invite waits.")
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                if let refusal {
                    Text(verbatim: refusal).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                HStack(spacing: Space.s3) {
                    if !atLimit {
                        Button(answering ? "Accepting" : "Accept") { answer(join: true) }
                            .buttonStyle(.borderedProminent)
                    }
                    Button("Not now") { answer(join: false) }
                        .buttonStyle(.bordered)
                }
                .disabled(answering)
            }
        }
    }

    private func answer(join: Bool) {
        answering = true
        Task {
            let outcome: SyncService.StepAnswer
            if join {
                outcome = await sync.joinClub(club.id)
            } else {
                outcome = await sync.declineClub(club.id)
            }
            answering = false
            refusal = ClubSteps.problem(outcome)
        }
    }
}

/// One of the lifter's clubs on Running clubs: name, the month against its
/// goal with days left, the bar, and their own part.
struct ClubCard: View {
    let club: ClubRecord
    let today: String

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s2) {
                HStack {
                    ClubSummary(club: club)
                    Chevron()
                }
                if let mine = ClubText.mine(club, today: today) {
                    Text(verbatim: mine).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                }
                if let closing = ClubText.closing(club) {
                    Text(verbatim: closing).font(.topsetFootnote).foregroundStyle(Palette.attention)
                }
            }
            .contentShape(.rect)
        }
    }
}

/// A club's name, people and the month's bar, for a row.
struct ClubSummary: View {
    let club: ClubRecord

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: club.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: "\(ClubText.month(club)) · \(ClubText.people(club))")
                    .font(.topsetFootnote)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
            }
            ClubBar(fill: ClubText.fill(club))
        }
        .accessibilityElement(children: .combine)
    }
}

/// The month's distance against the goal, as one rounded bar.
struct ClubBar: View {
    let fill: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Palette.ink.opacity(0.08))
                Capsule().fill(Palette.accent).frame(width: proxy.size.width * fill)
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}

/// A club pushed from the list.
struct ClubRoute: Hashable {
    let clubID: String
}

/// What a club step's answer says to the lifter, or nil when it went through.
enum ClubSteps {
    static func problem(_ answer: SyncService.StepAnswer) -> String? {
        switch answer {
        case .done: nil
        case .refused(let why): why
        case .needsAccount: String(localized: "Sign in to run in clubs.")
        case .offline: String(localized: "Connect to the internet and try again.")
        }
    }
}
