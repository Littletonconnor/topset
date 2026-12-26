import DesignSystem
import SwiftUI

/// A cardio page's figures in one card, a row each: the name over what it is
/// or how it moved, and the number to read on the right. `last` can add a row of its own.
struct CardioFigures<Last: View>: View {
    let figures: [CardioFigure]
    @ViewBuilder var last: Last

    var body: some View {
        VStack(spacing: 0) {
            ForEach(figures) { figure in
                if figure.id != figures.first?.id { divider }
                CardioFigureRow(title: figure.title, detail: detail(figure)) {
                    Text(verbatim: figure.value).foregroundStyle(Palette.ink)
                }
            }
            if Last.self != EmptyView.self {
                if !figures.isEmpty { divider }
                last
            }
        }
        .cardSurface()
    }

    private var divider: some View {
        Divider().overlay(Palette.separator).padding(.leading, Space.s4)
    }

    /// "↑ 0:24 faster since October" with the gain in green, or the words alone.
    private func detail(_ figure: CardioFigure) -> Text? {
        guard let gained = figure.gained else { return figure.detail.map { Text(verbatim: $0) } }
        let size = Text("\(Image(systemName: "arrow.up")) \(gained)")
            .fontWeight(.semibold).foregroundStyle(Palette.statusUp)
        return Text("\(size) \(Text(verbatim: figure.detail ?? ""))")
    }
}

extension CardioFigures where Last == EmptyView {
    init(figures: [CardioFigure]) { self.init(figures: figures) { EmptyView() } }
}

/// One of the rows.
struct CardioFigureRow<Value: View>: View {
    let title: String
    var detail: Text?
    @ViewBuilder let value: Value

    var body: some View {
        SideBySide {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                if let detail { detail.font(.topsetFootnote).foregroundStyle(Palette.ink2) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } trailing: {
            value.font(.topsetHeadline)
        }
        .monospacedDigit()
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: HitTarget.min)
        .accessibilityElement(children: .combine)
    }
}
