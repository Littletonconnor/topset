import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Running clubs: invites waiting on an answer, then the lifter's clubs, each
/// with the month's distance against its goal. New club starts one with
/// friends. A club opens its own page.
struct ClubsScreen: View {
    let sync: SyncService

    @Query private var states: [FriendsState]
    @State private var making = false
    @State private var answering: String?
    @State private var refusal: String?

    private var clubs: ClubsRecord { states.first?.clubs ?? .empty }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                if clubs.clubs.isEmpty {
                    EmptyCard(
                        systemImage: "figure.run", title: "Run as a club",
                        message: "Pick a name and invite friends. Each month you share one distance goal."
                    ) {
                        CardButton("New club", systemImage: "plus") { making = true }
                    }
                } else {
                    list
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .navigationTitle("Running clubs")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("New club", systemImage: "plus") { making = true }
            }
        }
        .refreshable { await sync.syncNow() }
        .sheet(isPresented: $making) {
            NewClubSheet(friends: states.first?.tab.people.filter { !$0.me } ?? [], sync: sync)
        }
        .alert(
            "This club can't be joined",
            isPresented: Binding(get: { refusal != nil }, set: { if !$0 { refusal = nil } })
        ) {
            Button("OK") { refusal = nil }
        } message: {
            Text(verbatim: refusal ?? "")
        }
    }

    private var list: some View {
        VStack(spacing: 0) {
            ForEach(Array(clubs.clubs.enumerated()), id: \.element.id) { index, club in
                if index > 0 { Divider().padding(.leading, Space.s4) }
                if club.state == .invited {
                    invite(club)
                } else {
                    NavigationLink(value: ClubRoute(clubID: club.id)) {
                        HStack {
                            ClubSummary(club: club)
                            Chevron()
                        }
                        .padding(.horizontal, Space.s4)
                        .padding(.vertical, Space.s3)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .cardSurface()
    }

    private func invite(_ club: ClubRecord) -> some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: club.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: "\(ClubText.invite(club)) · \(ClubText.people(club))")
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
            HStack(spacing: Space.s3) {
                Button(answering == club.id ? "Joining" : "Join") { answer(club, join: true) }
                    .buttonStyle(.borderedProminent)
                Button("Not now") { answer(club, join: false) }
                    .buttonStyle(.bordered)
            }
            .disabled(answering != nil)
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func answer(_ club: ClubRecord, join: Bool) {
        answering = club.id
        Task {
            let outcome = join ? await sync.joinClub(club.id) : await sync.declineClub(club.id)
            answering = nil
            refusal = ClubSteps.problem(outcome)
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
    static func problem(_ answer: SyncService.ClubAnswer) -> String? {
        switch answer {
        case .done: nil
        case .refused(let why): why
        case .needsAccount: String(localized: "Sign in to run in clubs.")
        case .offline: String(localized: "Connect to the internet and try again.")
        }
    }
}
