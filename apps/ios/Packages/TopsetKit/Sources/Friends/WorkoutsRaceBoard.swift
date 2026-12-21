import Contracts
import DesignSystem
import Store
import SwiftUI

/// A group race: this week's places with points and days, the top 3 and the
/// reader with the people either side, then everyone behind All N people.
struct WorkoutsRaceBoard: View {
    let challenge: ChallengeRecord
    let today: String
    @State private var all = false

    var body: some View {
        let table = ChallengeBoardText.standings(challenge)
        let mine = table.firstIndex(where: \.me)
        let shown: [Int?] =
            all ? Array(table.indices) : ChallengeBoardText.shownPlaces(count: table.count, mine: mine)
        VStack(alignment: .leading, spacing: Space.s4) {
            BoardHero(
                number: mine.map { ChallengeBoardText.ordinal($0 + 1) } ?? "–", unit: "this week",
                line: ChallengeBoardText.raceLine(challenge))
            VStack(spacing: 0) {
                ForEach(Array(shown.enumerated()), id: \.offset) { index, place in
                    if index > 0 { Divider().padding(.leading, 68) }
                    if let place {
                        row(place, table[place])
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
            Text("300 points for doing your whole plan, shared out by day, and more for new bests.")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .padding(.horizontal, Space.s1)
        }
    }

    private func row(_ place: Int, _ member: ChallengeMemberRecord) -> some View {
        HStack(spacing: Space.s2) {
            Text(verbatim: "\(place + 1)")
                .font(.topsetFootnote.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(place == 0 ? Palette.ink : Palette.ink2)
                .frame(width: 20)
                .padding(.leading, Space.s3)
            BoardRow(member: member, line: ChallengeBoardText.days(member)) {
                Text(verbatim: "\(Int((member.score ?? 0).rounded()))")
                    .font(.topsetHeadline)
                    .monospacedDigit()
                    .foregroundStyle(member.me ? Palette.ink : Palette.ink2)
            }
            .padding(.leading, -Space.s4)
        }
    }
}
