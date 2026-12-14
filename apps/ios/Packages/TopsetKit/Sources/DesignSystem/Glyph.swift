import SwiftUI

/// Topset's own icons. Each is a custom symbol in `Glyphs.xcassets`, named
/// after the SF Symbol it replaces ("chevron.right", "square.and.pencil"), so
/// a screen names an icon the way it would name a system one and still gets
/// Topset's drawing: one 1.75 pt round stroke on a 24 pt grid with soft
/// corners, sized and aligned with text like any symbol. The Apple logo and
/// any name the set lacks fall back to the system symbol. Each SVG draws
/// Regular-S, Regular-M and Regular-L: toolbars, menus and list rows ask for
/// the small or large scale and show nothing when it is missing.
public enum Glyph {
    /// Every icon the set draws.
    public static let names: Set<String> = [
        "arrow.down", "arrow.forward.circle.fill", "arrow.left.arrow.right", "arrow.right",
        "arrow.triangle.swap", "arrow.up", "arrow.up.arrow.down", "arrow.up.forward.app",
        "arrow.up.right", "arrow.uturn.backward", "bed.double", "bell", "bubble.left",
        "calendar", "calendar.badge.clock", "calendar.badge.exclamationmark", "calendar.badge.minus",
        "calendar.fill", "chart.bar", "chart.bar.doc.horizontal", "chart.bar.fill",
        "chart.line.uptrend.xyaxis", "chart.xyaxis.line", "checkmark", "checkmark.circle",
        "checkmark.circle.fill", "checkmark.seal.fill", "chevron.down", "chevron.forward",
        "chevron.left", "chevron.right", "chevron.up", "circle.lefthalf.filled", "clock",
        "clock.arrow.circlepath", "delete.left", "doc.badge.ellipsis", "doc.on.doc",
        "doc.questionmark", "doc.text.magnifyingglass", "dot.radiowaves.left.and.right", "dumbbell",
        "ellipsis", "envelope", "exclamationmark.circle", "exclamationmark.circle.fill",
        "exclamationmark.octagon.fill", "exclamationmark.triangle.fill", "externaldrive.badge.checkmark",
        "figure", "figure.strengthtraining.traditional", "flag", "flag.checkered", "flag.fill", "flame",
        "forward", "hand.thumbsdown", "heart", "heart.fill", "house", "house.fill", "info.circle",
        "laptopcomputer.and.arrow.down", "link", "list.bullet", "list.bullet.rectangle",
        "list.bullet.rectangle.fill", "lock", "magnifyingglass", "minus", "minus.circle", "moon.fill",
        "note.text", "paperplane.fill", "pencil", "person", "person.crop.circle",
        "person.crop.circle.fill", "person.fill", "pin", "pin.slash", "play", "play.fill", "plus",
        "plus.circle", "questionmark.bubble.fill", "scalemass", "slider.horizontal.3", "sparkle",
        "sparkles", "sparkles.rectangle.stack", "square.and.arrow.down", "square.and.arrow.up",
        "square.and.pencil", "square.grid.2x2", "square.split.1x2", "square.stack.3d.up.fill", "star",
        "tablecells", "thermometer.low", "timer", "trash", "trophy.fill", "waveform.path.ecg",
        "wifi.slash", "xmark", "xmark.circle", "xmark.circle.fill",
    ]

    /// The bundle that holds `Glyphs.xcassets`.
    static let bundle = Bundle.module

    /// The image for a symbol name: Topset's drawing when the set has one,
    /// otherwise the system symbol.
    public static func image(_ name: String) -> Image {
        names.contains(name) ? Image(name, bundle: bundle) : Image(systemName: name)
    }
}

extension Image {
    /// Topset's icon for an SF Symbol name, such as `Image(glyph: "trash")`.
    public init(glyph name: String) {
        self = Glyph.image(name)
    }
}

extension Label where Title == Text, Icon == Image {
    public init(_ titleKey: LocalizedStringKey, glyph name: String) {
        self.init {
            Text(titleKey)
        } icon: {
            Glyph.image(name)
        }
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, glyph name: String) {
        self.init {
            Text(title)
        } icon: {
            Glyph.image(name)
        }
    }
}

extension Button where Label == SwiftUI.Label<Text, Image> {
    public init(
        _ titleKey: LocalizedStringKey, glyph name: String, role: ButtonRole? = nil, action: @escaping () -> Void
    ) {
        self.init(role: role, action: action) { SwiftUI.Label(titleKey, glyph: name) }
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(
        _ title: S, glyph name: String, role: ButtonRole? = nil, action: @escaping () -> Void
    ) {
        self.init(role: role, action: action) { SwiftUI.Label(title, glyph: name) }
    }
}

extension Menu where Label == SwiftUI.Label<Text, Image> {
    public init(_ titleKey: LocalizedStringKey, glyph name: String, @ViewBuilder content: () -> Content) {
        self.init(content: content) { SwiftUI.Label(titleKey, glyph: name) }
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, glyph name: String, @ViewBuilder content: () -> Content) {
        self.init(content: content) { SwiftUI.Label(title, glyph: name) }
    }
}

extension ContentUnavailableView where Label == SwiftUI.Label<Text, Image>, Description == Text?, Actions == EmptyView {
    public init(_ titleKey: LocalizedStringKey, glyph name: String, description: Text? = nil) {
        self.init {
            SwiftUI.Label(titleKey, glyph: name)
        } description: {
            description
        }
    }

    @_disfavoredOverload
    public init<S: StringProtocol>(_ title: S, glyph name: String, description: Text? = nil) {
        self.init {
            SwiftUI.Label(title, glyph: name)
        } description: {
            description
        }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.s3) {
        Label("Reports", glyph: "chart.bar.doc.horizontal")
        Label("Change log", glyph: "clock.arrow.circlepath")
        Label("Ask your AI", glyph: "sparkles").foregroundStyle(Palette.accentText)
        HStack(spacing: Space.s4) {
            ForEach(["house", "list.bullet.rectangle", "calendar", "person.crop.circle"], id: \.self) {
                Image(glyph: $0).font(.title2)
            }
        }
    }
    .padding()
    .background(Palette.bg)
}
