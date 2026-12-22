import DesignSystem
import Store
import SwiftUI
import Training

/// The part of a share card that lists lifts: what it was, one big line, its
/// figures, a recap's bars, then a row for each lift with its top set or how
/// far it moved. A story with room to spare draws the first lift large.
struct ShareCardList: View {
    let moment: ShareMoment
    let size: ShareCard.Size
    let weights: Bool

    /// Rows a card holds; one more lift than that turns the last row into "2 more lifts".
    static func rows(_ size: ShareCard.Size) -> Int { size == .square ? 6 : 14 }
    /// The most rows a story draws the lift's drawing above.
    static let rowsUnderDrawing = 7

    /// The lifts a card shows, and how many it leaves for "2 more lifts".
    static func fitted(_ lines: [ShareMoment.Line], in size: ShareCard.Size) -> (
        shown: [ShareMoment.Line], more: Int
    ) {
        let rows = rows(size)
        guard lines.count > rows else { return (lines, 0) }
        return (Array(lines.prefix(rows - 1)), lines.count - rows + 1)
    }

    private var drawing: String? {
        size == .story && moment.lines.count <= Self.rowsUnderDrawing ? moment.exerciseID : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: moment.kicker).font(.topsetCallout)
            Text(verbatim: moment.title)
                .font(.topsetLargeTitle)
                .monospacedDigit()
                .minimumScaleFactor(0.6)
            Text(verbatim: weights ? moment.detail : moment.detailWithoutWeights)
                .font(.topsetFootnote)
                .opacity(0.85)
            Spacer(minLength: Space.s2)
            if let drawing {
                ExerciseIcon(drawing, size: 170).frame(maxWidth: .infinity)
                Spacer(minLength: Space.s2)
            }
            if !moment.bars.isEmpty {
                RecapBars(
                    bars: moment.bars, height: size == .square ? 48 : 90, fill: Palette.onAccent,
                    ink: Palette.onAccent, quiet: Palette.onAccent
                )
                .padding(.bottom, moment.lines.isEmpty ? 0 : Space.s3)
            }
            lifts
        }
        .lineLimit(1)
        .padding(.top, Space.s2)
    }

    private var lifts: some View {
        let fitted = Self.fitted(moment.lines, in: size)
        return VStack(alignment: .leading, spacing: Space.s1) {
            if moment.kind == .workout, weights, !moment.lines.isEmpty {
                HStack {
                    Text("Top sets")
                    Spacer()
                    Text(verbatim: WeightUnit.current.symbol)
                }
                .font(.topsetLabel)
                .opacity(0.85)
            }
            ForEach(Array(fitted.shown.enumerated()), id: \.offset) { _, line in row(line) }
            if fitted.more > 0 {
                Text(verbatim: "\(fitted.more) more lifts").font(.topsetCallout).opacity(0.85)
            }
        }
    }

    private func row(_ line: ShareMoment.Line) -> some View {
        HStack(spacing: Space.s1) {
            Text(verbatim: line.name).font(.topsetCallout)
            if line.isBest { NewBestMark(.star) }
            Spacer(minLength: Space.s2)
            Text(verbatim: weights ? line.figure : line.figureWithoutWeights)
                .font(.topsetCallout.weight(.bold))
                .monospacedDigit()
                .fixedSize()
        }
    }
}
