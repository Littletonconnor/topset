import SwiftUI

/// One part of a page that holds several, such as Your progress on Today: a
/// bold sentence-case title, an optional text button on its right, and the
/// content under it.
public struct TitledSection<Content: View>: View {
    private let title: LocalizedStringKey
    private let action: (title: LocalizedStringKey, run: () -> Void)?
    private let content: Content

    /// - Parameter action: the text button on the right, such as Pinned's Edit.
    public init(
        _ title: LocalizedStringKey, action: (title: LocalizedStringKey, run: () -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.action = action
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s2)
                if let action {
                    Button(action.title, action: action.run)
                        .font(.topsetCallout.weight(.semibold))
                        .foregroundStyle(.tint)
                        .buttonStyle(.plain)
                        .frame(minHeight: HitTarget.min)
                        .padding(.vertical, -Space.s3)
                }
            }
            content
        }
    }
}

#Preview {
    TitledSection("Your progress", action: ("See all", {})) {
        Card { Text(verbatim: "New best on Barbell Row").font(.topsetHeadline) }
    }
    .padding()
    .background(Palette.bg)
}
