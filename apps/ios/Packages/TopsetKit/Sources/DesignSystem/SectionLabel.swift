import SwiftUI

/// The short uppercase label above a group: TODAY, EXERCISES, NEW BESTS.
public struct SectionLabel: View {
    private let title: Text
    private let accent: Bool

    /// - Parameter accent: volt-as-text, for the date eyebrow above a title.
    public init(_ title: LocalizedStringKey, accent: Bool = false) {
        self.title = Text(title)
        self.accent = accent
    }

    /// A label made at run time, such as a formatted date.
    public init(verbatim title: String, accent: Bool = false) {
        self.title = Text(verbatim: title)
        self.accent = accent
    }

    public var body: some View {
        title
            .font(.topsetLabel)
            .textCase(.uppercase)
            .tracking(0.96)
            .foregroundStyle(accent ? Palette.accentText : Palette.ink2)
            .accessibilityAddTraits(.isHeader)
    }
}

#Preview {
    VStack(alignment: .leading) {
        SectionLabel("Wednesday 2 December", accent: true)
        SectionLabel("Exercises")
    }
    .padding()
    .background(Palette.bg)
}
