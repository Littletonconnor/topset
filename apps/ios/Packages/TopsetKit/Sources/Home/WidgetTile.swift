import DesignSystem
import SwiftUI

/// The frame every Home widget sits in: a label in its data colour, the
/// picture and number, and a verdict of at most three words. Sizes follow the
/// iPhone's widget families, so a small one is a square and a large one two
/// rows tall.
struct WidgetTile<Content: View>: View {
    let label: String
    let systemImage: String
    let tint: Color
    let size: WidgetSizeClass
    /// When the figure is from, on the label's line: "Dec 7–13", "Last night".
    var corner: String?
    var verdict: Verdict?
    /// Gold for 24 hours after a record, a goal reached or a block done.
    var event = false
    /// A tile that opens a screen ends its label line with a chevron, as
    /// Health's cards do.
    var opens = false
    @ViewBuilder let content: Content
    /// Tiles grow with the text in them, so larger sizes don't cut figures off.
    @ScaledMetric(relativeTo: .body) private var textScale: CGFloat = 1
    private var height: CGFloat { size.height(scaled: textScale) }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack(spacing: 5) {
                Image(systemName: systemImage).font(.caption.weight(.bold))
                Text(label).font(.topsetLabel).lineLimit(1).layoutPriority(1)
                if corner != nil || opens { Spacer(minLength: Space.s1) }
                if let corner {
                    Text(verbatim: corner).font(.caption.weight(.medium)).foregroundStyle(Palette.ink2).lineLimit(1)
                        .layoutPriority(-1)
                }
                if opens {
                    Image(systemName: "chevron.right").font(.caption2.weight(.semibold)).foregroundStyle(Palette.ink3)
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(event ? Palette.onRecord : tint)
            content.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            if let verdict { VerdictText(verdict: verdict, onEvent: event) }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, minHeight: height, maxHeight: height, alignment: .topLeading)
        .background(background, in: .rect(cornerRadius: Radius.xl, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var background: AnyShapeStyle {
        event
            ? AnyShapeStyle(
                LinearGradient(
                    colors: [Palette.recordFillTop, Palette.recordFillBottom], startPoint: .top, endPoint: .bottom))
            : AnyShapeStyle(Palette.widgetSurface)
    }
}

/// How tall each size is; small and medium share a row height.
enum WidgetSizeClass {
    case small
    case medium
    case large

    var height: CGFloat {
        switch self {
        case .small, .medium: 164
        case .large: 340
        }
    }

    /// The height grown with the text size, up to 2.2×; `textScale` is a
    /// `@ScaledMetric` of 1 relative to body.
    func height(scaled textScale: CGFloat) -> CGFloat {
        height * min(max(textScale, 1), 2.2)
    }
}

/// What a widget's number means, always as a symbol and words, never colour alone.
/// Green is up or on track, orange needs attention, grey is neutral. Never red.
struct Verdict: Equatable {
    enum Tone {
        case up
        case attention
        case neutral
    }

    let tone: Tone
    let words: String

    static func up(_ words: String) -> Self { Self(tone: .up, words: words) }
    static func attention(_ words: String) -> Self { Self(tone: .attention, words: words) }
    static func neutral(_ words: String) -> Self { Self(tone: .neutral, words: words) }
}

struct VerdictText: View {
    let verdict: Verdict
    var onEvent = false

    var body: some View {
        Label(verdict.words, systemImage: systemImage)
            .font(.topsetFootnote.weight(.semibold))
            .lineLimit(1)
            .foregroundStyle(onEvent ? Palette.onRecord : colour)
    }

    private var systemImage: String {
        switch verdict.tone {
        case .up: "arrow.up.right"
        case .attention: "exclamationmark.circle.fill"
        case .neutral: "minus"
        }
    }

    private var colour: Color {
        switch verdict.tone {
        case .up: Palette.statusUp
        case .attention: Palette.attention
        case .neutral: Palette.ink2
        }
    }
}

/// A big number with its unit, tabular so it never jitters.
struct WidgetNumber: View {
    let value: String
    var unit: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(verbatim: value).numberStyle(.lg).foregroundStyle(Palette.ink).lineLimit(1)
                .minimumScaleFactor(0.7)
            if let unit { Text(verbatim: unit).font(.topsetCallout).foregroundStyle(Palette.ink2) }
        }
    }
}

/// A widget with too little to show yet: its shape dashed, one sentence and,
/// when something fixes it, one button.
struct EmptyWidgetBody: View {
    let sentence: String
    var fix: (title: String, action: () -> Void)?
    /// The dashed outline of the picture still to come; off where no picture ever comes.
    var outline = true

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            if outline {
                RoundedRectangle(cornerRadius: Radius.sm)
                    .strokeBorder(Palette.ink3, style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                    .frame(height: 36)
            }
            Text(sentence).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                .lineLimit(3).fixedSize(horizontal: false, vertical: true)
            if let fix {
                Button(fix.title, action: fix.action).font(.topsetFootnote.weight(.semibold))
                    .foregroundStyle(Palette.accentText)
            }
        }
    }
}
