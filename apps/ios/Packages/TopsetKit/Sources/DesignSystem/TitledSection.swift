import SwiftUI

/// One part of a page that holds several, such as Your progress on Today: a
/// bold sentence-case title, an optional text button on its right, and the
/// content under it.
public struct TitledSection<Trailing: View, Content: View>: View {
    private let title: LocalizedStringKey
    private let trailing: Trailing
    private let content: Content

    private init(title: LocalizedStringKey, trailing: Trailing, content: Content) {
        self.title = title
        self.trailing = trailing
        self.content = content
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            SectionTitle(title: title, trailing: trailing)
            content
        }
    }
}

/// The title of a `TitledSection`, and its text button.
struct SectionTitle<Trailing: View>: View {
    let title: LocalizedStringKey
    let trailing: Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.topsetTitle3).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
            Spacer(minLength: Space.s2)
            if Trailing.self != EmptyView.self {
                trailing
                    .font(.topsetCallout.weight(.semibold))
                    .foregroundStyle(.tint)
                    .buttonStyle(.plain)
                    .frame(minHeight: HitTarget.min)
                    .padding(.vertical, -Space.s3)
            }
        }
    }
}

/// A `TitledSection` as a section of a list whose content is cards of its
/// own: the title is the section's header, so the list never rounds it off.
public struct TitledListSection<Trailing: View, Content: View>: View {
    private let title: LocalizedStringKey
    private let trailing: Trailing
    private let content: Content

    public init(
        _ title: LocalizedStringKey, @ViewBuilder link: () -> Trailing, @ViewBuilder content: () -> Content
    ) {
        self.title = title
        trailing = link()
        self.content = content()
    }

    public var body: some View {
        Section {
            content
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        } header: {
            SectionTitle(title: title, trailing: trailing)
                .textCase(nil)
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: Space.s3, trailing: 0))
        }
    }
}

extension TitledListSection where Trailing == EmptyView {
    public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.init(title, link: { EmptyView() }, content: content)
    }
}

extension TitledSection where Trailing == EmptyView {
    public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) {
        self.init(title: title, trailing: EmptyView(), content: content())
    }
}

extension TitledSection where Trailing == Button<Text> {
    /// - Parameter action: the text button on the right, such as Pinned's Edit.
    public init(
        _ title: LocalizedStringKey, action: (title: LocalizedStringKey, run: () -> Void),
        @ViewBuilder content: () -> Content
    ) {
        self.init(title: title, trailing: Button(action.title, action: action.run), content: content())
    }
}

extension TitledSection {
    /// - Parameter link: a text link on the right that pushes the section's own page, such as Friends' See all.
    public init(
        _ title: LocalizedStringKey, @ViewBuilder link: () -> Trailing, @ViewBuilder content: () -> Content
    ) {
        self.init(title: title, trailing: link(), content: content())
    }
}

#Preview {
    TitledSection("Your progress", action: ("See all", {})) {
        Card { Text(verbatim: "New best on Barbell Row").font(.topsetHeadline) }
    }
    .padding()
    .background(Palette.bg)
}
