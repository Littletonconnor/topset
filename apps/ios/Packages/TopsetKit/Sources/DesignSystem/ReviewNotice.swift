import SwiftUI

/// A line a review wants you to read: a warning with an optional fix, an
/// error that blocks the main action, or a quiet all-clear.
public struct ReviewNotice: View {
    public enum Tone: Sendable {
        case warning
        case error
        case clear
    }

    private let tone: Tone
    private let title: String
    private let detail: String?

    public init(_ tone: Tone, title: String, detail: String? = nil) {
        self.tone = tone
        self.title = title
        self.detail = detail
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
            Image(glyph: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(color)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: title)
                    .font(tone == .clear ? .topsetFootnote : .topsetCallout.weight(.semibold))
                    .foregroundStyle(tone == .clear ? Palette.ink2 : Palette.ink)
                if let detail {
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(tone == .clear ? 0 : Space.s4)
        .background(background, in: .rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .combine)
    }

    private var symbol: String {
        switch tone {
        case .warning: "exclamationmark.triangle.fill"
        case .error: "exclamationmark.octagon.fill"
        case .clear: "checkmark.circle"
        }
    }

    private var color: Color {
        switch tone {
        case .warning: Palette.caution
        case .error: Palette.alert
        case .clear: Palette.ready
        }
    }

    private var background: Color {
        switch tone {
        case .warning: Palette.surface1
        case .error: Palette.alert.opacity(0.12)
        case .clear: .clear
        }
    }
}

/// The AI's reason in its own words, set off by a blue rule.
public struct ReviewQuote: View {
    private let text: String

    public init(_ text: String) {
        self.text = text
    }

    public var body: some View {
        Text(verbatim: text)
            .font(.topsetBody)
            .foregroundStyle(Palette.ink)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.leading, Space.s4)
            .overlay(alignment: .leading) { Capsule().fill(Palette.accentText).frame(width: 3) }
            .accessibilityLabel(Text("Why: \(text)"))
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.s4) {
        ReviewQuote("Your squat and bench rose every week for 3 weeks. Fewer reps on main lifts.")
        ReviewNotice(.warning, title: "Back goes to 27 sets a week", detail: "Most lifters grow on 10–20.")
        ReviewNotice(.error, title: "This draft is out of date", detail: "Accepting it would undo your edit.")
        ReviewNotice(.clear, title: "Topset checked it: nothing new to look at.")
    }
    .padding()
    .background(Palette.bg)
}
