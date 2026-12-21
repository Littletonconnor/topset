import Contracts
import DesignSystem
import Store
import SwiftUI

/// Week together: one week, two plans, one shared result. The big number is
/// the days left between you; each person's row shows their week and a
/// check once their plan is kept.
struct BothOfUsBoard: View {
    let challenge: ChallengeRecord
    /// You first, then the friend, each with their week: worked out once, never in `body`.
    private let rows: [(member: ChallengeMemberRecord, week: [ChallengeBoardText.WeekDay], kept: Bool)]
    private let hero: String
    private let line: String

    init(challenge: ChallengeRecord, today: String) {
        self.challenge = challenge
        rows = ([ChallengeBoardText.me(challenge)].compactMap { $0 } + ChallengeBoardText.others(challenge)).map {
            (member: $0, week: ChallengeBoardText.weekDays($0, today: today), kept: ChallengeBoardText.kept($0))
        }
        hero = ChallengeBoardText.bothToGo(challenge)
        line = ChallengeBoardText.bothLine(challenge) ?? String(localized: "Each of you keeps your own plan")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: hero).font(.topsetTitle2).foregroundStyle(Palette.ink)
                Text(verbatim: line).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
            }
            .accessibilityElement(children: .combine)
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                    if index > 0 { Divider().padding(.leading, 68) }
                    BoardRow(member: row.member, line: ChallengeBoardText.days(row.member)) {
                        HStack(spacing: Space.s2) {
                            WeekStrip(days: row.week)
                            Image(systemName: row.kept ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(row.kept ? Palette.accent : Palette.ink3)
                                .accessibilityLabel(row.kept ? Text("Plan kept") : Text("Plan not kept yet"))
                        }
                    }
                }
            }
            .cardSurface()
        }
    }
}
