import DesignSystem
import SwiftUI

/// A season's end under its result: each member's weeks as bars, the 10 that
/// counted solid and the rest faint, then the season's awards in ink.
struct SeasonRecapCard: View {
    let recap: SeasonRecapText

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            SectionLabel("The season")
            Card {
                VStack(alignment: .leading, spacing: Space.s3) {
                    ForEach(recap.members) { member in weeks(member) }
                    Text("Each person’s best 10 weeks count.")
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                }
            }
            if !recap.awards.isEmpty {
                Card {
                    VStack(alignment: .leading, spacing: Space.s3) {
                        ForEach(recap.awards) { award in
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: award.name).font(.topsetBody).foregroundStyle(Palette.ink)
                                    Text(verbatim: award.who).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                                }
                            } icon: {
                                Image(systemName: award.symbol).foregroundStyle(Palette.ink)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
        }
    }

    private func weeks(_ member: SeasonRecapText.Member) -> some View {
        let large = typeSize.isAccessibilitySize
        let layout =
            large
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s1))
            : AnyLayout(HStackLayout(alignment: .bottom, spacing: Space.s3))
        return layout {
            Text(verbatim: member.name)
                .font(member.me ? .topsetHeadline : .topsetBody)
                .foregroundStyle(Palette.ink)
                .maxLines(1)
                .frame(width: large ? nil : 72, alignment: .leading)
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(Array(member.weeks.enumerated()), id: \.offset) { index, share in
                    let counted = member.counted.indices.contains(index) && member.counted[index]
                    RoundedRectangle(cornerRadius: 2)
                        .fill(member.me ? Palette.accent : Palette.ink2)
                        .opacity(counted ? 1 : 0.3)
                        .frame(maxWidth: .infinity)
                        .frame(height: max(2, 28 * (share ?? 0)))
                }
            }
            .frame(height: 28, alignment: .bottom)
            .accessibilityHidden(true)
        }
    }
}
