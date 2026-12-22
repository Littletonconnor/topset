import SwiftUI

/// A draft from an AI waiting for the lifter. One design everywhere a draft
/// shows: `.full` on the Programs tab and in the change log, `.compact` on
/// Home, on a program and in a workout.
///
/// The title is the program's or the change's own name; facts (weeks, days,
/// when it starts) go on the meta line, never in the title. One Review pill:
/// Accept and Reject live on the review screen. Tapping anywhere on the card
/// reviews it too.
public struct ProposalCard: View {
    public enum Style: Sendable {
        case full
        case compact
    }

    private let style: Style
    private let author: String
    private let kind: String
    private let title: String
    private let meta: String?
    private let reason: String?
    private let time: String?
    private let framed: Bool
    private let onReview: () -> Void

    /// - Parameters:
    ///   - author: the AI's name, "Claude".
    ///   - kind: what it is, lowercase: "new program", "change", "change to today".
    ///   - meta: the facts under the title, "8 weeks · 5 days a week" (full only).
    ///   - reason: the AI's reason, two lines at most (full only).
    ///   - time: when it came, "2h ago" (full only).
    ///   - framed: false as a row of a card that holds other rows, which brings its own surface.
    public init(
        _ style: Style, author: String, kind: String, title: String, meta: String? = nil, reason: String? = nil,
        time: String? = nil, framed: Bool = true, onReview: @escaping () -> Void
    ) {
        self.style = style
        self.author = author
        self.kind = kind
        self.title = title
        self.meta = meta
        self.reason = reason
        self.time = time
        self.framed = framed
        self.onReview = onReview
    }

    public var body: some View {
        Group {
            switch style {
            case .full: full
            case .compact: compact
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(Frame(shown: framed))
        .contentShape(.rect(cornerRadius: Radius.xl))
        .onTapGesture(perform: onReview)
        // One element: the card reads as its text, and its one action is the Review button.
        .accessibilityElement(children: .combine)
    }

    /// The card's own surface, left off when it is a row of another card.
    private struct Frame: ViewModifier {
        let shown: Bool

        func body(content: Content) -> some View {
            if shown { content.cardSurface() } else { content }
        }
    }

    private var byline: String { "\(author) · \(kind)" }

    private var full: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.s2) {
                AIMark(client: author.lowercased(), size: 24)
                Text(verbatim: byline).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
                    .lineLimit(1)
                Spacer(minLength: Space.s2)
                if let time {
                    Text(verbatim: time).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink).lineLimit(2)
                .padding(.top, Space.s3)
            if let meta {
                Text(verbatim: meta).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            if let reason, !reason.isEmpty {
                Text(verbatim: reason).font(.topsetCallout.weight(.regular)).foregroundStyle(Palette.ink2)
                    .lineLimit(2)
                    .padding(.top, Space.s2)
            }
            review.padding(.top, Space.s2)
        }
        .padding(Space.s4)
    }

    private var compact: some View {
        HStack(spacing: Space.s3) {
            AIMark(client: author.lowercased(), size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink).lineLimit(2)
                Text(verbatim: byline).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(1)
            }
            Spacer(minLength: Space.s2)
            review
        }
        .padding(.vertical, Space.s1)
        .padding(.leading, Space.s4)
        .padding(.trailing, Space.s3)
    }

    private var review: some View {
        Button("Review", action: onReview).buttonStyle(.pillProminent)
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        ProposalCard(
            .full, author: "Claude", kind: "new program", title: "Strength 5-Day",
            meta: "8 weeks · 5 days a week · starts Monday",
            reason: "Eight weeks of strength across five days. Stop sets with 1 to 3 reps left.", time: "2h ago"
        ) {}
        ProposalCard(.compact, author: "Claude", kind: "change to today", title: "Lighter day") {}
    }
    .padding()
    .background(Palette.bg)
}
