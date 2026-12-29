import SwiftUI

/// Rows in one card on a page that opens on a sky, a line between each, laid out as a form lays them out: a name, and
/// what it is set to on the right.
public struct PageRows<Rows: View>: View {
    private let rows: Rows

    public init(@ViewBuilder rows: () -> Rows) {
        self.rows = rows()
    }

    public var body: some View {
        VStack(spacing: 0) {
            Group(subviews: rows) { rows in
                ForEach(rows) { row in
                    if row.id != rows.first?.id { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                    row
                        .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
                        .padding(.horizontal, Space.s4)
                        .padding(.vertical, Space.s2)
                        .contentShape(.rect)
                }
            }
        }
        .font(.topsetBody)
        .foregroundStyle(Palette.ink)
        .labeledContentStyle(PageRowStyle())
        .buttonStyle(.plain)
        .cardSurface()
    }
}

/// A name and its value at either end of a row; at the largest text the value goes under it.
struct PageRowStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        SideBySide(alignment: .center) {
            configuration.label
        } trailing: {
            configuration.content.foregroundStyle(Palette.ink2)
        }
    }
}

/// A row that opens a page: its words and a chevron.
public struct PageLink<Label: View>: View {
    private let label: Label

    public init(@ViewBuilder label: () -> Label) {
        self.label = label()
    }

    public var body: some View {
        HStack(spacing: Space.s3) {
            label.frame(maxWidth: .infinity, alignment: .leading)
            Chevron()
        }
        .frame(minHeight: 28)
        .contentShape(.rect)
    }
}

extension PageLink where Label == PageWords {
    public init(_ title: LocalizedStringKey, detail: LocalizedStringKey? = nil) {
        self.init { PageWords(title: title, detail: detail) }
    }
}

/// A row's name over a quiet line of what it does.
public struct PageWords: View {
    private let title: LocalizedStringKey
    private let detail: LocalizedStringKey?

    public init(title: LocalizedStringKey, detail: LocalizedStringKey?) {
        self.title = title
        self.detail = detail
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
            if let detail { Text(detail).font(.topsetFootnote).foregroundStyle(Palette.ink2) }
        }
        .multilineTextAlignment(.leading)
    }
}
