import SwiftUI

/// Who made a change and when, at the top of a review: the AI's mark, your
/// person glyph, or both overlapping for an AI draft you edited.
public struct ReviewAuthor: View {
    public enum Who: Hashable, Sendable {
        /// An AI, by the name its connection gives: "Claude".
        case ai(String)
        case you
        case aiEditedByYou(String)
        /// An undo: the arrow, not a person.
        case undo
    }

    private let who: Who
    private let name: String
    private let meta: String

    public init(_ who: Who, name: String, meta: String) {
        self.who = who
        self.name = name
        self.meta = meta
    }

    public var body: some View {
        HStack(spacing: Space.s3) {
            ReviewAvatar(who)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: name).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                Text(verbatim: meta).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The 36 pt circle for a change's author, also used on change log rows.
public struct ReviewAvatar: View {
    private let who: ReviewAuthor.Who
    private let size: CGFloat

    public init(_ who: ReviewAuthor.Who, size: CGFloat = 36) {
        self.who = who
        self.size = size
    }

    public var body: some View {
        Group {
            switch who {
            case .ai(let name): AIMark(client: name.lowercased(), size: size)
            case .you: glyph("person.fill")
            case .undo: glyph("arrow.uturn.backward")
            case .aiEditedByYou(let name):
                HStack(spacing: -size * 0.3) {
                    AIMark(client: name.lowercased(), size: size)
                    glyph("person.fill")
                        .overlay(Circle().stroke(Palette.bg, lineWidth: 2.5))
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func glyph(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(Palette.ink)
            .frame(width: size, height: size)
            .background(Palette.surface2, in: .circle)
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.s4) {
        ReviewAuthor(.ai("Claude"), name: "Claude", meta: "Suggested today at 7:42")
        ReviewAuthor(.you, name: "Your edit", meta: "Not saved yet")
        ReviewAuthor(.aiEditedByYou("Claude"), name: "Claude, edited by you", meta: "You changed 1 thing")
    }
    .padding()
    .background(Palette.bg)
}
