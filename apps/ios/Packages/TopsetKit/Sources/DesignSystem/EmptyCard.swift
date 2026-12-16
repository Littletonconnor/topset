import SwiftUI

/// A section with nothing in it yet, on a screen that has other things: an
/// SF Symbol in secondary ink with no tile behind it, a title that says what to do ("Plan your training"),
/// one sentence, and at most two `CardButton`s. Build it yourself comes
/// first and blue, because Topset works without AI; the AI button names the
/// connected app ("Ask Claude"). No caption under the buttons.
///
/// A whole screen with nothing on it uses `ContentUnavailableView` instead.
public struct EmptyCard<Actions: View>: View {
    private let systemImage: String
    private let title: Text
    private let message: Text
    private let actions: Actions

    public init(
        systemImage: String, title: LocalizedStringKey, message: LocalizedStringKey,
        @ViewBuilder actions: () -> Actions
    ) {
        self.systemImage = systemImage
        self.title = Text(title)
        self.message = Text(message)
        self.actions = actions()
    }

    public var body: some View {
        Card(.hero) {
            VStack(alignment: .leading, spacing: 0) {
                Image(systemName: systemImage)
                    .font(.topsetSymbolCard)
                    .foregroundStyle(Palette.ink2)
                    .accessibilityHidden(true)
                title
                    .font(.topsetTitle3)
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, Space.s3)
                message
                    .font(.topsetCallout.weight(.regular))
                    .foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Space.s2)
                VStack(spacing: Space.s2) { actions }
                    .padding(.top, Space.s4)
            }
        }
    }
}

#Preview {
    EmptyCard(
        systemImage: "list.bullet", title: "Plan your training",
        message: "A program sets each week’s workouts and adds weight when your reps say you’re ready."
    ) {
        CardButton("Build it yourself", systemImage: "pencil") {}
        CardButton("Ask Claude", .gray) {}.leading(AIMark(client: "claude", size: 24))
    }
    .padding()
    .background(Palette.bg)
}
