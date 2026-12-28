import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// One of your trophies, opened from your shelf or your case: how many times, then each time it was won,
/// and one tap to play that challenge again; a row opens that result's page. A friend's
/// case shows only the trophy and its count.
struct TrophyStorySheet: View {
    let sync: SyncService
    @Environment(\.dismiss) private var dismiss
    @State private var story: TrophyStoryText
    @State private var revealing: RaceResultRoute?
    @State private var starting: RaceStart?
    @Query private var states: [FriendsState]
    @State private var colors: [String: PlateColor] = [:]
    private let kind: TrophyKind

    init(
        kind: TrophyKind, count: Int, past: [ChallengeResultRecord], months: [AutomaticChallengesRecord.Win],
        sync: SyncService
    ) {
        self.kind = kind
        self.sync = sync
        _story = State(initialValue: TrophyStoryText(kind: kind, count: count, past: past, months: months))
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: Space.s2) {
                        TrophyPicture(kind: kind, width: 132)
                            .padding(.bottom, Space.s2)
                        Text(verbatim: story.title).font(.topsetTitle2).foregroundStyle(Palette.ink)
                        Text(verbatim: story.line).font(.topsetBody).foregroundStyle(Palette.ink2)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }
                if !story.wins.isEmpty {
                    Section {
                        ForEach(story.wins) { win in
                            if win.opens {
                                Button {
                                    revealing = RaceResultRoute(id: win.id)
                                } label: {
                                    row(win)
                                }
                                .buttonStyle(.plain)
                            } else {
                                row(win)
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            .safeAreaBar(edge: .bottom) { again }
            .sheet(item: $starting) { RaceStartSheet(start: $0, sync: sync) }
            .sheet(item: $revealing) { route in RaceResultScreen(resultID: route.id, sync: sync) }
        }
        .presentationDetents([.medium, .large])
        .onChange(of: states.first?.version, initial: true) {
            colors = FriendsWeek.colors(states.first?.tab.people ?? [])
        }
    }

    @ViewBuilder
    private var again: some View {
        if let race = kind.race {
            PrimaryButton("Play it again", systemImage: "flag.checkered") { starting = RaceStart(kind: race) }
                .padding(.horizontal, Space.s4)
                .padding(.bottom, Space.s2)
        }
    }

    private func row(_ win: TrophyStoryText.Win) -> some View {
        HStack(spacing: Space.s3) {
            if let friend = win.friend {
                FriendFace(id: friend.athleteID, name: friend.displayName, size: 38, color: colors[friend.athleteID])
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: win.what).font(.topsetBody).foregroundStyle(Palette.ink)
                Text(verbatim: win.day)
                    .font(.topsetFootnote)
                    .monospacedDigit()
                    .foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s2)
            if win.opens {
                Image(systemName: "chevron.right")
                    .font(.topsetFootnote.weight(.semibold))
                    .foregroundStyle(Palette.ink3)
            }
        }
        .frame(minHeight: HitTarget.min)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
