import DesignSystem
import Store
import SwiftUI
import Training

/// The page's one big card: time, then distance, then up to three small
/// figures a row, four as two and two.
struct RunSummaryFigures: View {
    let entry: RunEntry
    let steps: Int?
    let words: RunSummaryWords
    let onFix: ((Double) -> Void)?
    private let scale = DistanceUnit.long

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: timeText(entry.seconds)).runFigure(lead: true).foregroundStyle(Palette.ink)
                    .accessibilityLabel(Text("Time"))
                    .accessibilityValue(Text(verbatim: timeText(entry.seconds)))
                HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
                    distance
                    Spacer(minLength: Space.s2)
                    if let onFix { TreadmillFix(metres: entry.metres, onFix: onFix) }
                }
                Divider().overlay(Palette.separator).padding(.vertical, Space.s3)
                LazyVGrid(columns: columns, alignment: .leading, spacing: Space.s3) {
                    ForEach(figures) { figure in
                        StatFigure(
                            LocalizedStringKey(figure.label), value: figure.value, unit: figure.unit,
                            tint: figure.isHeart ? Palette.dataHRV : Palette.ink)
                    }
                }
            }
        }
    }

    private var distance: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s1) {
            Text(verbatim: String(format: "%.2f", scale.value(ofMetres: entry.metres)))
                .runFigure(lead: false).foregroundStyle(Palette.ink)
            Text(verbatim: words.unitText).font(.topsetTitle3).foregroundStyle(Palette.ink2)
        }
        .accessibilityElement(children: .combine)
    }

    private var figures: [RunSummaryWords.Figure] {
        words.figures(metres: entry.metres, seconds: entry.seconds, steps: steps, detail: entry.detail)
    }

    private var columns: [GridItem] {
        let across = figures.count == 4 ? 2 : 3
        return Array(repeating: GridItem(.flexible(), spacing: Space.s4, alignment: .topLeading), count: across)
    }
}
