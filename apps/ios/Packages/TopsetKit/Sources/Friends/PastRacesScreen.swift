import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Past races, and the challenges from before them: the reader's trophy case, then every result of the last
/// year by month, newest first, with who won and everyone's score. A row
/// opens that result's page, and a trophy its story.
struct PastRacesScreen: View {
    let sync: SyncService

    @Query private var states: [FriendsState]
    @State private var revealing: RaceResultRoute?
    @State private var story: TrophyCountRecord?
    /// The results by month, worked out when the results change, never in `body`.
    @State private var months: [(month: String, results: [ChallengeResultRecord])] = []

    private var challenges: ChallengesRecord { states.first?.challenges ?? .empty }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                TrophyCase(trophies: challenges.trophies, title: "Your trophies") { story = $0 }
                ForEach(months, id: \.month) { group in
                    VStack(alignment: .leading, spacing: Space.s3) {
                        SectionLabel(verbatim: group.month)
                        VStack(spacing: 0) {
                            ForEach(Array(group.results.enumerated()), id: \.element.id) { index, result in
                                if index > 0 { Divider().padding(.leading, Space.s4) }
                                row(result)
                            }
                        }
                        .cardSurface()
                    }
                }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
        .background(Palette.bg)
        .onChange(of: challenges.past, initial: true) { _, past in months = Self.months(past) }
        .sheet(item: $revealing) { route in RaceResultScreen(resultID: route.id, sync: sync) }
        .sheet(item: $story) { trophy in
            TrophyStorySheet(kind: trophy.kind, count: trophy.count, past: challenges.past, sync: sync)
        }
        .navigationTitle("Past races")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Results grouped by the month they ended ("2026-12", read off the date
    /// string), in the order the server sent them; each month's name is
    /// formatted once.
    static func months(_ past: [ChallengeResultRecord]) -> [(month: String, results: [ChallengeResultRecord])] {
        var groups: [(key: Substring, results: [ChallengeResultRecord])] = []
        for result in past {
            let key = result.to.prefix(7)
            if groups.last?.key == key {
                groups[groups.count - 1].results.append(result)
            } else {
                groups.append((key, [result]))
            }
        }
        return groups.map { group in
            let name = group.results.first.flatMap { LocalDate.date(from: $0.to) }
            return (name.map { $0.formatted(.dateTime.month(.wide).year()) } ?? String(group.key), group.results)
        }
    }

    private func row(_ result: ChallengeResultRecord) -> some View {
        Button {
            revealing = RaceResultRoute(id: result.id)
        } label: {
            rowLabel(result)
        }
        .buttonStyle(.plain)
    }

    private func rowLabel(_ result: ChallengeResultRecord) -> some View {
        HStack(spacing: Space.s3) {
            rowText(result)
            Image(systemName: "chevron.right")
                .font(.topsetFootnote.weight(.semibold))
                .foregroundStyle(Palette.ink3)
        }
        .padding(Space.s4)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private func rowText(_ result: ChallengeResultRecord) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: ChallengeText.outcome(result))
                .font(.topsetHeadline)
                .foregroundStyle(Palette.ink)
            Text(
                verbatim: result.members.map { member in
                    "\(member.me ? "You" : FriendsText.firstName(member.displayName)) "
                        + ChallengeText.resultScore(member, kind: result.kind)
                }.joined(separator: " · ")
            )
            .font(.topsetFootnote)
            .foregroundStyle(Palette.ink2)
            .maxLines(3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
