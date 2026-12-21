import Contracts
import DesignSystem
import Store
import SwiftUI

/// A group miles race over 4 weeks: the reader's place by distance so far,
/// everyone's total with this week under each name, then last week's top 3.
/// Distance only, never pace or routes.
struct MilesRaceBoard: View {
    let challenge: ChallengeRecord
    /// Everyone by distance and the line under the number, worked out once, never in `body`.
    private let table: [ChallengeMemberRecord]
    private let gap: String
    @State private var all = false

    init(challenge: ChallengeRecord) {
        self.challenge = challenge
        table = ChallengeBoardText.raceTable(challenge)
        gap = ChallengeBoardText.raceGap(challenge)
    }

    var body: some View {
        let mine = table.firstIndex(where: \.me)
        let shown: [Int?] =
            all ? Array(table.indices) : ChallengeBoardText.shownPlaces(count: table.count, mine: mine)
        VStack(alignment: .leading, spacing: Space.s4) {
            BoardHero(
                number: mine.map { ChallengeBoardText.ordinal($0 + 1) } ?? "–", unit: "overall",
                line: gap)
            VStack(spacing: 0) {
                ForEach(Array(shown.enumerated()), id: \.offset) { index, place in
                    if index > 0 { Divider().padding(.leading, 68) }
                    if let place {
                        row(table[place])
                    } else {
                        Text("···").font(.topsetFootnote).foregroundStyle(Palette.ink3).frame(minHeight: 28)
                            .accessibilityHidden(true)
                    }
                }
                if !all && shown.compactMap({ $0 }).count < table.count {
                    Divider().padding(.leading, Space.s4)
                    Button {
                        all = true
                    } label: {
                        HStack {
                            Text("All \(table.count) people").font(.topsetBody).foregroundStyle(.tint)
                            Spacer()
                        }
                        .padding(.horizontal, Space.s4)
                        .frame(minHeight: HitTarget.min)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
            .cardSurface()
            if let week = challenge.lastWeek, !week.places.isEmpty {
                LastWeekPodium(week: week) { ChallengeText.distance($0) }
            }
            Text("Runs tracked or from Apple Health all count. Most \(ChallengeArrival.distanceWord) in 4 weeks wins.")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .padding(.horizontal, Space.s1)
        }
    }

    private func row(_ member: ChallengeMemberRecord) -> some View {
        BoardRow(member: member, line: ChallengeBoardText.raceWeek(member)) {
            Text(verbatim: ChallengeText.distance(member.totalM ?? 0))
                .font(.topsetHeadline)
                .monospacedDigit()
                .foregroundStyle(member.me ? Palette.ink : Palette.ink2)
        }
    }
}
