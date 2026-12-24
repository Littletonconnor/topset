import SwiftUI

/// One question answered with a tap: a few short answers side by side, the
/// chosen one blue. A second tap on it takes the answer back, so nobody has to
/// answer. Where they don't fit in a row they stack two by two.
public struct PillChoice: View {
    /// One answer, and the value it stands for.
    public struct Option: Identifiable {
        public let id: String
        let title: String

        public init(id: String, title: String) {
            self.id = id
            self.title = title
        }
    }

    private let question: LocalizedStringKey
    private let options: [Option]
    private let selected: String?
    private let onPick: (String?) -> Void

    /// - Parameter onPick: gets the answer's id, or nil when it is taken back.
    public init(
        _ question: LocalizedStringKey, options: [Option], selected: String?, onPick: @escaping (String?) -> Void
    ) {
        self.question = question
        self.options = options
        self.selected = selected
        self.onPick = onPick
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(question).font(.topsetHeadline).foregroundStyle(Palette.ink)
            ViewThatFits(in: .horizontal) {
                // Each answer is at least as wide as its words, and they share the room left.
                HStack(spacing: Space.s2) { ForEach(options) { pill($0, whole: true) } }
                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: Space.s2), GridItem(.flexible())], spacing: Space.s1
                ) {
                    ForEach(options) { pill($0) }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cue(.selection, trigger: selected)
    }

    /// - Parameter whole: its words are never cut short, so a longer answer takes more of the row.
    private func pill(_ option: Option, whole: Bool = false) -> some View {
        let on = option.id == selected
        return Button {
            onPick(on ? nil : option.id)
        } label: {
            Text(verbatim: option.title)
                .font(.topsetFootnote.weight(.semibold))
                .lineLimit(1)
                .fixedSize(horizontal: whole, vertical: false)
                .foregroundStyle(on ? Palette.onAccent : Palette.ink)
                .padding(.horizontal, Space.s2)
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(on ? Palette.accent : Palette.fillControl, in: .capsule)
                .frame(minHeight: HitTarget.min)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

#Preview {
    Card {
        PillChoice(
            "How hard was it?",
            options: ["Easy", "Moderate", "Hard", "All out"].map { .init(id: $0, title: $0) }, selected: "Hard"
        ) { _ in }
    }
    .padding()
    .background(Palette.bg)
}
