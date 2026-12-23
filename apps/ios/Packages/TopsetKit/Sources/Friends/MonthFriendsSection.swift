import Contracts
import DesignSystem
import SwiftUI

/// Friends in the month, under the lifter's own recap: the three awards,
/// then everyone's month against their own plan. Nobody is ranked; a friend
/// who keeps a figure private just leaves it out.
struct MonthFriendsSection: View {
    let record: FriendsMonthRecord
    let month: Date
    /// Each person's colour by athlete id, the same as on the bar and the trail.
    let colors: [String: PlateColor]

    private var awards: [FriendsMonthRecord.AwardKind] {
        FriendsMonthRecord.AwardKind.allCases.filter { RecapText.winners($0, in: record) != nil }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            SectionLabel("Friends in \(RecapText.monthName(month))")
            if !awards.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(awards.enumerated()), id: \.element) { index, kind in
                        if index > 0 { Divider().padding(.leading, 72) }
                        award(kind)
                    }
                }
                .cardSurface()
            }
            VStack(spacing: 0) {
                ForEach(Array(record.people.enumerated()), id: \.element.id) { index, person in
                    if index > 0 { Divider().padding(.leading, 68) }
                    HStack(spacing: Space.s3) {
                        FriendFace(
                            id: person.athleteID, name: person.displayName, me: person.me,
                            color: colors[person.athleteID])
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: person.me ? "You" : person.displayName)
                                .font(person.me ? .topsetHeadline : .topsetBody)
                                .foregroundStyle(Palette.ink)
                                .maxLines(1)
                            Text(verbatim: RecapText.row(person))
                                .font(.topsetFootnote)
                                .monospacedDigit()
                                .foregroundStyle(Palette.ink2)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, Space.s4)
                    .padding(.vertical, Space.s2)
                    .frame(minHeight: 60)
                    .accessibilityElement(children: .combine)
                }
            }
            .cardSurface()
        }
    }

    /// The award as a plate of its own, then what it is for and whoever won it.
    private func award(_ kind: FriendsMonthRecord.AwardKind) -> some View {
        HStack(spacing: Space.s3) {
            TrophyPlate(RecapText.symbol(kind), color: .blue, size: 44)
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: RecapText.award(kind)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    HStack(spacing: Space.s2) {
                        ForEach(RecapText.won(kind, in: record)) { person in
                            FriendFace(
                                id: person.athleteID, name: person.displayName, me: person.me, size: 24,
                                color: colors[person.athleteID])
                        }
                        Text(verbatim: RecapText.winners(kind, in: record) ?? "")
                            .font(.topsetHeadline)
                            .foregroundStyle(Palette.ink)
                    }
                }
            } trailing: {
                if let figure = RecapText.winningFigure(kind, in: record) {
                    Text(verbatim: figure).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: 72)
        .accessibilityElement(children: .combine)
    }
}
