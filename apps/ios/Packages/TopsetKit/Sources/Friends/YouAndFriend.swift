import Contracts
import DesignSystem
import SwiftUI

/// On a friend's page: what the two of you did together, a row each. It takes no space until there is something.
struct YouAndFriend: View {
    let friend: FriendRecord
    let record: HeadToHeadRecord?
    let runs: RunsTogetherCount?
    /// Whether this phone has a challenge you two finished, for the row to open.
    let hasPast: Bool

    var body: some View {
        let challenges = Self.challenges(record, against: friend.firstName)
        let runs = RanWithText.together(self.runs)
        if challenges != nil || runs != nil {
            TitledSection("You and \(friend.firstName)") {
                VStack(spacing: 0) {
                    if let challenges { challengesRow(challenges) }
                    if challenges != nil, runs != nil { Divider().padding(.leading, Space.s4) }
                    if let runs { row("Runs together", runs, opens: false) }
                }
                .cardSurface()
            }
        }
    }

    /// "You won 3, Maya won 2"; nil before any.
    static func challenges(_ record: HeadToHeadRecord?, against name: String) -> String? {
        guard let record, record.won + record.lost + record.tied > 0 else { return nil }
        let tied = record.tied == 1 ? String(localized: "Tied once") : String(localized: "Tied \(record.tied) times")
        if record.won + record.lost == 0 { return tied }
        let won = String(localized: "You won \(record.won), \(name) won \(record.lost)")
        return record.tied == 0 ? won : "\(won). \(tied)"
    }

    @ViewBuilder
    private func challengesRow(_ words: String) -> some View {
        if hasPast {
            NavigationLink(
                value: ChallengesTogetherRoute(friendID: friend.athleteID, name: friend.firstName)
            ) { row("Challenges", words, opens: true) }
            .buttonStyle(.plain)
        } else {
            row("Challenges", words, opens: false)
        }
    }

    private func row(_ title: LocalizedStringKey, _ words: String, opens: Bool) -> some View {
        HStack(spacing: Space.s2) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: words).font(.topsetFootnote).foregroundStyle(Palette.ink2).monospacedDigit()
            }
            .maxLines(3)
            Spacer(minLength: Space.s2)
            if opens { Chevron() }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 64)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
