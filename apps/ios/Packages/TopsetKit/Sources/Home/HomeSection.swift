import DesignSystem
import Foundation
import SwiftUI

/// One part of Home: a bold sentence-case title, an optional note or link on
/// the right, and its content under it.
struct HomeSection<Content: View>: View {
    let title: LocalizedStringKey
    /// A short note on the right, such as "Apple Health" or the week's dates.
    let note: Text?
    /// A text button on the right in place of the note, such as Pinned's Edit.
    let action: (title: LocalizedStringKey, run: () -> Void)?
    @ViewBuilder let content: Content

    init(
        _ title: LocalizedStringKey, note: Text? = nil, action: (title: LocalizedStringKey, run: () -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.note = note
        self.action = action
        self.content = content()
    }

    var body: some View {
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
                } else {
                    note?.font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            content
        }
    }
}

/// A row inside a Home card: an icon or date, a title and a line under it,
/// and whatever sits on the right.
struct HomeRow<Leading: View, Trailing: View>: View {
    @ViewBuilder let leading: Leading
    let title: String
    let detail: String?
    @ViewBuilder let trailing: Trailing

    var body: some View {
        HStack(spacing: Space.s3) {
            leading
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink).lineLimit(1)
                if let detail {
                    Text(verbatim: detail).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(2)
                }
            }
            Spacer(minLength: Space.s2)
            trailing
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: 60)
        .contentShape(.rect)
    }
}
