import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// Past challenges: the reader's trophy case, then every result of the last
/// year by month, newest first, with who won and everyone's score.
struct PastChallengesScreen: View {
    @Query private var states: [FriendsState]

    private var challenges: ChallengesRecord { states.first?.challenges ?? .empty }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s5) {
                TrophyCase(trophies: challenges.trophies, title: "Your trophies")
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
        .navigationTitle("Past challenges")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Results grouped by the month they ended, in the order the server sent them.
    private var months: [(month: String, results: [ChallengeResultRecord])] {
        var groups: [(month: String, results: [ChallengeResultRecord])] = []
        for result in challenges.past {
            let month = LocalDate.date(from: result.to).map { $0.formatted(.dateTime.month(.wide).year()) } ?? ""
            if groups.last?.month == month {
                groups[groups.count - 1].results.append(result)
            } else {
                groups.append((month, [result]))
            }
        }
        return groups
    }

    private func row(_ result: ChallengeResultRecord) -> some View {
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
            .lineLimit(3)
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
