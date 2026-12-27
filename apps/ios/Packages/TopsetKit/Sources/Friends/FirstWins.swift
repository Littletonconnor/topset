import Contracts
import DesignSystem
import SwiftUI

/// Under the first trophy, three challenges to win it at. A row opens that one, ready to send.
struct FirstWins: View {
    let onStart: (Race.Kind) -> Void

    /// One to do at home, one on the program and one on foot, so there is something for everyone.
    static let kinds: [TrophyKind] = [.pushUpsWon, .weekWon, .milesWon]

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            SectionLabel("Good ones to start with")
            VStack(spacing: 0) {
                ForEach(Self.kinds, id: \.self) { kind in
                    if kind != Self.kinds.first { Divider().padding(.leading, 76) }
                    if let race = kind.race {
                        Button {
                            onStart(race)
                        } label: {
                            row(kind, race)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .cardSurface()
        }
    }

    private func row(_ kind: TrophyKind, _ race: Race.Kind) -> some View {
        HStack(spacing: Space.s4) {
            TrophyPlate(ChallengeText.trophySymbol(kind), color: ChallengeText.trophyColor(kind), size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: RaceText.name(race)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                Text(verbatim: RaceText.hint(race)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
