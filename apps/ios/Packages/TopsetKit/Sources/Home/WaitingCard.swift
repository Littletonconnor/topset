import DesignSystem
import Foundation
import Store
import SwiftUI

/// What waits for the lifter's answer, under Today's card: how last week
/// went, then each draft from an AI. One card with a row each, built alike: a mark,
/// what it is, a line under it and one pill, so a few things waiting stay
/// shorter than the workout above them. Home leaves the card out with nothing
/// waiting.
struct WaitingCard: View {
    let review: WeeklyCheckIn?
    let drafts: [Proposal]
    let onWeek: (WeeklyCheckIn) -> Void
    let onReview: (Proposal) -> Void

    var body: some View {
        VStack(spacing: 0) {
            if let review {
                WeekWentRow(review: review) { onWeek(review) }
            }
            ForEach(Array(drafts.enumerated()), id: \.element.id) { index, draft in
                if index > 0 || review != nil { divider }
                ProposalCard(
                    .compact, author: draft.authorName, kind: draft.cardKind, title: draft.cardTitle, framed: false
                ) { onReview(draft) }
            }
        }
        .cardSurface()
    }

    /// Starts under the words, past the mark.
    private var divider: some View {
        Divider().overlay(Palette.separator).padding(.leading, Space.s4 + WeekWentRow.mark + Space.s3)
    }
}

/// "How week 3 went" as a row: the week and what it came to. Last week's
/// waits until it is opened or a week has passed; in a program's last week the
/// row asks what's next instead.
struct WeekWentRow: View {
    let review: WeeklyCheckIn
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
                Image(systemName: review.asksWhatsNext ? "arrow.forward.circle" : "calendar")
                    .font(.topsetSymbolCard)
                    .foregroundStyle(Palette.ink2)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .frame(width: Self.mark, height: Self.mark)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: Self.headline(review)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: Self.detail(review))
                        .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if !stacked { Spacer(minLength: Space.s2) }
            Button(review.asksWhatsNext ? "Choose" : "See", action: open).buttonStyle(.pillProminent)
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

    /// "How week 3 went", or "What's next?" in the program's last week.
    static func headline(_ review: WeeklyCheckIn) -> String {
        review.asksWhatsNext
            ? String(localized: "What’s next?") : String(localized: "How week \(review.week) went")
    }

    /// "4 of 4 workouts · 1 suggestion", or "Upper Lower ends Sunday" in its last week.
    static func detail(_ review: WeeklyCheckIn, now: Date = .now) -> String {
        guard let next = review.nextBlock else { return review.summary }
        return String(localized: "\(review.programName) ends \(next.endsText(now: now))")
    }
}
