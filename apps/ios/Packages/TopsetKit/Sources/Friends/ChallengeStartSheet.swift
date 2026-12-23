import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// What the start sheet opens with: a friend already picked (from their page
/// or the first-friend card), a kind already picked, or a rematch.
struct ChallengeStart: Identifiable {
    var friend: FriendRecord?
    var kind: ChallengeKind?
    var lifts: [String] = []
    var rematch: ChallengeSpecRecord?
    /// Opens straight on the monthly group form (Miles together, every month).
    var monthly = false
    var id: String {
        "\(friend?.athleteID ?? "-"):\(kind?.rawValue ?? "-"):\(rematch?.id ?? "-"):\(monthly)"
    }
}

/// Start a challenge: one sheet with a One friend | A group switch, then
/// what that side can play, lifting first and running second. Each row says
/// its length and how you win in a few words; picking one shows its details,
/// its three steps and who joins, before anything is sent. Opens from Start
/// on Today and in Friends, and from Challenge on a friend's page.
struct ChallengeStartSheet: View {
    let start: ChallengeStart
    let tab: FriendsTabRecord
    let sync: SyncService

    @Environment(\.dismiss) private var dismiss
    @Environment(\.practice) private var practice
    @Query private var states: [FriendsState]
    @State private var who: ChallengeGuide.Who = .friend

    var body: some View {
        NavigationStack {
            if start.monthly {
                MonthlyGroupForm(friends: tab.people.filter { !$0.me }, sync: sync) { dismiss() }
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(role: .close) { dismiss() }
                        }
                    }
            } else if let kind = start.kind {
                details(kind, isRoot: true)
            } else {
                kinds
                    .navigationDestination(for: ChallengeKind.self) { kind in
                        if practice != nil, let running = running(kind) {
                            ChallengeScreen(challengeID: running.id, sync: sync)
                        } else {
                            details(kind, isRoot: false)
                        }
                    }
                    .navigationDestination(for: MonthlyGroupPick.self) { _ in
                        MonthlyGroupForm(friends: tab.people.filter { !$0.me }, sync: sync) { dismiss() }
                    }
            }
        }
    }

    /// In the guide, picking a kind that is under way opens it: a race is
    /// clearer seen than read about.
    private func running(_ kind: ChallengeKind) -> ChallengeRecord? {
        states.first?.challenges.running.first { $0.kind == kind && kind == .league }
    }

    private func details(_ kind: ChallengeKind, isRoot: Bool) -> some View {
        ChallengeSheet(
            kind: kind, friend: start.friend, tab: tab, lifts: start.lifts, sync: sync, rematch: start.rematch,
            isRoot: isRoot)
    }

    private var kinds: some View {
        let offer = ChallengeGuide.kinds(who)
        return List {
            if start.friend == nil {
                Picker("Who", selection: $who) {
                    ForEach(ChallengeGuide.Who.allCases, id: \.self) { Text(verbatim: $0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .overlay { groupRing }
                .practiceSpot(.groupSide, when: who == .group)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            Section("Lifting") { ForEach(offer.lifting, id: \.self, content: kindRow) }
            Section("Running") {
                ForEach(offer.running, id: \.self, content: kindRow)
                if who == .group { monthlyRow }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle(
            start.friend.map { "Challenge \(FriendsText.firstName($0.displayName))" } ?? "Start a challenge"
        )
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(role: .close) { dismiss() }
            }
        }
    }

    private func kindRow(_ kind: ChallengeKind) -> some View {
        NavigationLink(value: kind) {
            StartRow(
                name: ChallengeGuide.shortName(kind), length: ChallengeGuide.length(kind),
                line: ChallengeGuide.short(kind)
            ) { ChallengeGlyph(kind: kind) }
        }
        .modifier(RaceRing(isRace: kind == .league))
    }

    /// The guide rings the switch's second half, which has no view of its own.
    private var groupRing: some View {
        HStack(spacing: 0) {
            Color.clear
            Color.clear.practiceRing(.group, inside: true)
        }
        .allowsHitTesting(false)
    }

    /// Miles together, every month: what a running club was. At the limit it
    /// says why it can't start another.
    @ViewBuilder
    private var monthlyRow: some View {
        let full = ClubText.atLimit(states.first?.clubs ?? .empty)
        let row = StartRow(
            name: ChallengeText.kindName(.milesGoal), length: String(localized: "Every month"),
            line: full
                ? String(localized: "You're in 3 monthly groups. Leave one to start another.")
                : String(localized: "One \(ChallengeArrival.distanceWord) goal, every month.")
        ) { MonthlyGroupGlyph() }
        if full {
            row
        } else {
            NavigationLink(value: MonthlyGroupPick()) { row }
        }
    }
}

/// The monthly group row was picked on the start sheet.
private struct MonthlyGroupPick: Hashable {}

/// One row of the start sheet: a glyph, the name with its length, and how you win.
private struct StartRow<Lead: View>: View {
    let name: String
    let length: String
    let line: String
    @ViewBuilder let lead: Lead

    var body: some View {
        HStack(alignment: .top, spacing: Space.s3) {
            lead
            VStack(alignment: .leading, spacing: 2) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Space.s2) { heading }
                    VStack(alignment: .leading, spacing: 2) { heading }
                }
                Text(verbatim: line).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
        .padding(.vertical, Space.s1)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var heading: some View {
        Text(verbatim: name).font(.topsetBody).foregroundStyle(Palette.ink)
            .fixedSize(horizontal: false, vertical: true)
        Badge(verbatim: length)
    }
}

/// The guide rings the workouts race's row.
private struct RaceRing: ViewModifier {
    let isRace: Bool
    @Environment(\.practice) private var practice

    @ViewBuilder
    func body(content: Content) -> some View {
        if isRace, practice != nil {
            content.listRowBackground(
                Palette.surface1.practiceRing(.race, in: .rect(cornerRadius: Radius.xl), inside: true))
        } else {
            content
        }
    }
}
