import Contracts
import DesignSystem
import SwiftUI

/// Friends in the month, under the lifter's own recap: the three awards,
/// then everyone's month against their own plan. Nobody is ranked; a friend
/// who keeps a figure private just leaves it out.
struct MonthFriendsSection: View {
    let record: FriendsMonthRecord
    let month: Date

    private var awards: [FriendsMonthRecord.AwardKind] {
        FriendsMonthRecord.AwardKind.allCases.filter { MonthRecapText.winners($0, in: record) != nil }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            SectionLabel("Friends in \(MonthRecapText.monthName(month))")
            if !awards.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(awards.enumerated()), id: \.element) { index, kind in
                        if index > 0 { Divider().padding(.leading, 52) }
                        award(kind)
                    }
                }
                .cardSurface()
            }
            VStack(spacing: 0) {
                ForEach(Array(record.people.enumerated()), id: \.element.id) { index, person in
                    if index > 0 { Divider().padding(.leading, 68) }
                    HStack(spacing: Space.s3) {
                        FriendFace(name: person.displayName, me: person.me)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: person.me ? "You" : person.displayName)
                                .font(person.me ? .topsetHeadline : .topsetBody)
                                .foregroundStyle(Palette.ink)
                                .maxLines(1)
                            Text(verbatim: MonthRecapText.row(person))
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

    private func award(_ kind: FriendsMonthRecord.AwardKind) -> some View {
        HStack(spacing: Space.s3) {
            Image(systemName: MonthRecapText.symbol(kind))
                .inFixedShape()
                .foregroundStyle(Palette.ink2)
                .frame(width: 24)
                .accessibilityHidden(true)
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: MonthRecapText.award(kind)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    Text(verbatim: MonthRecapText.winners(kind, in: record) ?? "")
                        .font(.topsetHeadline)
                        .foregroundStyle(Palette.ink)
                }
            } trailing: {
                if let figure = MonthRecapText.winningFigure(kind, in: record) {
                    Text(verbatim: figure).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 60)
        .accessibilityElement(children: .combine)
    }
}
