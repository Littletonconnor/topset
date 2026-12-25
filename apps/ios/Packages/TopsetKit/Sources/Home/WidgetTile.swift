import DesignSystem
import SwiftUI

/// The card every pinned chart sits in: a label with its symbol in the data
/// colour and a chevron when a tap opens something, the number, at most one
/// picture, and one verdict line in plain words at the foot. It
/// hugs its content, so it never reads as a Home Screen widget inside the app;
/// the size only changes how much the picture shows.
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

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack(spacing: 5) {
                // One colour per card: the symbol carries the data colour, the words stay ink.
                Image(systemName: systemImage).font(.caption.weight(.bold))
                    .foregroundStyle(event ? Palette.onRecord : tint)
                Text(label).font(.topsetLabel).maxLines(1).layoutPriority(1)
                    .foregroundStyle(event ? Palette.onRecord : Palette.ink)
                if corner != nil || opens { Spacer(minLength: Space.s1) }
                if !typeSize.isAccessibilitySize { cornerText.layoutPriority(-1) }
                if opens {
                    Image(systemName: "chevron.right").font(.caption2.weight(.semibold))
                        .foregroundStyle(event ? Palette.onRecord : Palette.ink3)
                        .accessibilityHidden(true)
                }
            }
            // No room for both on one line at the largest text sizes.
            if typeSize.isAccessibilitySize { cornerText }
            // On the gold fill every word is dark: white or grey text there is unreadable in dark mode.
            content.frame(maxWidth: .infinity, alignment: .topLeading)
                .foregroundStyle(event ? AnyShapeStyle(Palette.onRecord) : AnyShapeStyle(.primary))
                .environment(\.onWidgetEvent, event)
            if let verdict { VerdictText(verdict: verdict, onEvent: event) }
        }
        .padding(Space.s4)
        // A card hugs what it shows; only a swiped stack, which fixes its height, stretches it.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(background, in: .rect(cornerRadius: Radius.xl, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var cornerText: some View {
        if let corner {
            Text(verbatim: corner).font(.caption.weight(.medium))
                .foregroundStyle(event ? Palette.onRecord : Palette.ink2).maxLines(1)
        }
    }

    private var background: AnyShapeStyle {
        event ? AnyShapeStyle(Palette.recordFill) : AnyShapeStyle(Palette.surface1)
    }
}

extension EnvironmentValues {
    /// Whether this tile is on the gold event fill, where text takes `Palette.onRecord`.
    @Entry var onWidgetEvent = false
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
        Group {
            // A neutral verdict is plain words: a dash before them reads as a minus sign.
            if let systemImage {
                Label(verdict.words, systemImage: systemImage)
            } else {
                Text(verbatim: verdict.words)
            }
        }
        .font(.topsetFootnote.weight(.semibold))
        .maxLines(1)
        .foregroundStyle(onEvent ? Palette.onRecord : colour)
    }

    private var systemImage: String? {
        switch verdict.tone {
        case .up: "arrow.up.right"
        case .attention: "exclamationmark.circle.fill"
        case .neutral: nil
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

/// A pinned card's number with its unit, tabular so it never jitters. No
/// larger than Today's own title, so nothing pinned outweighs the workout.
struct WidgetNumber: View {
    let value: String
    var unit: String?
    @Environment(\.onWidgetEvent) private var onEvent

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(verbatim: value).numberStyle(.md).foregroundStyle(onEvent ? Palette.onRecord : Palette.ink)
                .lineLimit(1).minimumScaleFactor(0.7)
            if let unit {
                Text(verbatim: unit).font(.topsetCallout).foregroundStyle(onEvent ? Palette.onRecord : Palette.ink2)
            }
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
