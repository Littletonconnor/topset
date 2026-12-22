import DesignSystem
import Foundation
import Store
import SwiftUI

/// What waits for the lifter's answer, under Today's card: a week's check-in,
/// then each draft from an AI. One card with a row each, built alike: a mark,
/// what it is, a line under it and one pill, so a few things waiting stay
/// shorter than the workout above them. Home leaves the card out with nothing
/// waiting.
struct WaitingCard: View {
    let checkIn: WeeklyCheckIn?
    let drafts: [Proposal]
    let onCheckIn: (WeeklyCheckIn) -> Void
    let onReview: (Proposal) -> Void

    var body: some View {
        VStack(spacing: 0) {
            if let checkIn {
                CheckInRow(checkIn: checkIn) { onCheckIn(checkIn) }
            }
            ForEach(Array(drafts.enumerated()), id: \.element.id) { index, draft in
                if index > 0 || checkIn != nil { divider }
                ProposalCard(
                    .compact, author: draft.authorName, kind: draft.cardKind, title: draft.cardTitle, framed: false
                ) { onReview(draft) }
            }
        }
        .cardSurface()
    }

    /// Starts under the words, past the mark.
    private var divider: some View {
        Divider().overlay(Palette.separator).padding(.leading, Space.s4 + CheckInRow.mark + Space.s3)
    }
}

/// A week's check-in as a row: the week, its verdict and Read. Last week's
/// waits until it is opened or a week has passed; in a block's last week the
/// row opens that week's, which holds the next block, and says so.
struct CheckInRow: View {
    let checkIn: WeeklyCheckIn
    let open: () -> Void

    /// As wide as an AI's mark on a draft, so both rows' words line up.
    static let mark: CGFloat = 36

    /// At the accessibility text sizes the button moves under the words, as on a draft's row.
    @Environment(\.dynamicTypeSize) private var typeSize
    private var stacked: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        let layout =
            stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s3))
            : AnyLayout(HStackLayout(spacing: Space.s3))
        layout {
            HStack(spacing: Space.s3) {
                Image(systemName: "checklist")
                    .font(.topsetSymbolCard)
                    .foregroundStyle(Palette.ink2)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .frame(width: Self.mark, height: Self.mark)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: headline).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: Self.detail(checkIn.verdict, isLastWeek: checkIn.isLastWeek))
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if !stacked { Spacer(minLength: Space.s2) }
            Button(checkIn.isLastWeek ? "Plan" : "Read", action: open).buttonStyle(.pillProminent)
        }
        .padding(.vertical, stacked ? Space.s4 : Space.s1)
        .padding(.leading, Space.s4)
        .padding(.trailing, Space.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
        .onTapGesture(perform: open)
        // One element: the row reads as its text, and its one action is the button.
        .accessibilityElement(children: .combine)
    }

    /// "Week 3 check-in", "Block 2 check-in" in its last week.
    private var headline: String {
        checkIn.isLastWeek
            ? String(localized: "Block \(checkIn.block) check-in")
            : String(localized: "Week \(checkIn.week) check-in")
    }

    /// "2 of 4 days", and in a block's last week what the row is for: "4 of 4 days · next block ready to plan".
    static func detail(_ verdict: String, isLastWeek: Bool) -> String {
        isLastWeek ? String(localized: "\(verdict) · next block ready to plan") : verdict
    }
}
