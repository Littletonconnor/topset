import DesignSystem
import SwiftUI

/// One of the two figures over a chart: "Weight", "215 lb" and how it moved.
struct ChartFigure: View {
    let title: String
    let value: String
    var unit: String?
    let detail: Text

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            SectionLabel(verbatim: title)
            HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                Text(verbatim: value)
                    .font(.system(.title, design: .rounded, weight: .bold)).monospacedDigit()
                    .foregroundStyle(Palette.ink)
                    .contentTransition(.numericText())
                if let unit {
                    Text(verbatim: unit).font(.topsetHeadline).foregroundStyle(Palette.ink2)
                }
            }
            detail.font(.topsetCallout.weight(.regular)).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// "↑ 10 lb since Jan 5", the gain in green, or a quiet note.
    static func text(_ change: LiftDots.Change, goesDown: Bool = false) -> Text {
        switch change {
        case .better(let size, let since):
            let arrow = Image(systemName: goesDown ? "arrow.down" : "arrow.up")
            let gain = Text("\(arrow) \(size)").fontWeight(.semibold).foregroundStyle(Palette.statusUp)
            return Text("\(gain) \(Text(verbatim: since).foregroundStyle(Palette.ink2))")
        case .note(let text):
            return Text(verbatim: text).foregroundStyle(Palette.ink2)
        }
    }
}
