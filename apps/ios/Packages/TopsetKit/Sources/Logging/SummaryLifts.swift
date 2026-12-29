import DesignSystem
import Store
import SwiftUI

/// Every lift of the workout in one card, in the order it was done: today on the left, next time on the right. Each
/// opens its sheet. While sets went without a rating, the first row adds them, since they can change the
/// weights under it.
struct SummaryLifts: View {
    let summary: WorkoutSummaryText.Summary
    /// The sets still to rate, offered in the first row; none shows no row.
    let missing: [WorkoutSet]
    /// What rating them gets the lifter.
    let whyRate: String?
    /// Opens the sheet that rates them.
    let rate: () -> Void
    let open: (WorkoutResult.NextTime) -> Void

    @Environment(\.effortScale) private var effort

    /// Where the guide scrolls Workout complete to.
    static let practiceID = "next-time"

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            header
            VStack(spacing: 0) {
                if !missing.isEmpty {
                    rateButton
                    divider
                }
                if let note = summary.next.note {
                    Text(verbatim: note).font(.topsetBody).foregroundStyle(Palette.ink2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(Space.s4)
                    divider
                }
                ForEach(summary.next.lifts) { lift in
                    if lift.id != summary.next.lifts.first?.id { divider.padding(.leading, SummaryLiftRow.inset) }
                    Button {
                        open(lift)
                    } label: {
                        SummaryLiftRow(
                            lift, isBest: summary.bests.contains(lift.id), short: summary.short[lift.id])
                    }
                    .buttonStyle(.plain)
                    .modifier(FirstRing(isFirst: lift.id == summary.next.leading?.id))
                }
            }
            .cardSurface()
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: Space.s2) {
            Text("Today").font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
            Spacer(minLength: Space.s2)
            SectionLabel("Next time")
            InfoButton(.progression)
        }
        .padding(.horizontal, Space.s1)
    }

    private var divider: some View { Divider().overlay(Palette.separator) }

    private var rateButton: some View {
        Button(action: rate) {
            HStack(spacing: Space.s3) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: MissingRatings.title(missing.count, effort: effort))
                        .font(.topsetHeadline)
                        .foregroundStyle(.tint)
                    if let whyRate {
                        Text(verbatim: whyRate).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Chevron()
            }
            .padding(.leading, Space.s4)
            .padding(.trailing, Space.s3)
            .padding(.vertical, Space.s3)
            .frame(minHeight: HitTarget.min)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// The guide points at the first weight that moves.
private struct FirstRing: ViewModifier {
    let isFirst: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if isFirst {
            content.practiceRing(.nextTime, in: .rect(cornerRadius: Radius.sm))
        } else {
            content
        }
    }
}
