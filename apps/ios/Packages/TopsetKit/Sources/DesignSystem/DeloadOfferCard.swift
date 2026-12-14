import SwiftUI

/// An early deload, offered after two lifts stall in one week: which lifts,
/// what the lighter week is, and on a program one tap to make next week
/// lighter. "Not now" puts it away; nothing changes until the lifter says so.
/// The workout summary and Home show it.
public struct DeloadOfferCard: View {
    private let headline: String
    private let detail: String
    /// Make next week lighter; nil without a program to change.
    private let take: (() -> Void)?
    private let dismiss: () -> Void

    public init(headline: String, detail: String, take: (() -> Void)?, dismiss: @escaping () -> Void) {
        self.headline = headline
        self.detail = detail
        self.take = take
        self.dismiss = dismiss
    }

    public var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                VStack(alignment: .leading, spacing: 2) {
                    SectionLabel("Lighter week")
                    Text(verbatim: headline).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
                HStack(spacing: Space.s2) {
                    if let take {
                        CardButton("Not now", .gray, action: dismiss)
                        CardButton("Make it lighter", .tinted, action: take)
                    } else {
                        CardButton("Got it", .gray, action: dismiss)
                    }
                }
            }
        }
    }
}

#Preview {
    VStack(spacing: Space.s3) {
        DeloadOfferCard(
            headline: "Back Squat and Bench Press stalled this week.",
            detail: "A lighter week next week helps them climb again: half the sets, 10% lighter.",
            take: {}, dismiss: {})
        DeloadOfferCard(
            headline: "Back Squat and Bench Press stalled this week.",
            detail: "A lighter week helps them climb again: half the sets, 10% lighter, RPE 6 or easier.",
            take: nil, dismiss: {})
    }
    .padding()
    .background(Palette.bg)
}
