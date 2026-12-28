import DesignSystem
import Store
import SwiftUI

/// Every lift in a workout on a shared picture, one line each with its top set,
/// in the largest type every row fits.
struct ShareCardList: View {
    let lines: [SharedWorkout.Line]
    let size: ShareCard.Size
    let weights: Bool

    /// Rows a picture holds; one more lift than that turns the last row into "2 more lifts".
    static func rows(_ size: ShareCard.Size) -> Int { size == .post ? 12 : 8 }
    /// The type a row can take, largest first.
    private static let typeSizes: [CGFloat] = [18, 17, 16, 15, 14, 13]

    /// The lifts a picture shows, and how many it leaves for "2 more lifts".
    static func fitted(_ lines: [SharedWorkout.Line], in size: ShareCard.Size) -> (
        shown: [SharedWorkout.Line], more: Int
    ) {
        let rows = rows(size)
        guard lines.count > rows else { return (lines, 0) }
        return (Array(lines.prefix(rows - 1)), lines.count - rows + 1)
    }

    /// One row's height: a story with many lifts closes them up, so the scene over them keeps its room.
    static func rowHeight(_ count: Int, in size: ShareCard.Size) -> CGFloat {
        size == .story && count > 5 ? 28 : 37
    }

    static func height(of lines: [SharedWorkout.Line], in size: ShareCard.Size) -> CGFloat {
        let count = min(lines.count, rows(size))
        return rowHeight(count, in: size) * CGFloat(count)
    }

    var body: some View {
        let fitted = Self.fitted(lines, in: size)
        let height = Self.rowHeight(min(lines.count, Self.rows(size)), in: size)
        ViewThatFits(in: .horizontal) {
            ForEach(Self.typeSizes, id: \.self) { type in
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(fitted.shown, id: \.exerciseID) { row($0, height: height, type: type) }
                    if fitted.more > 0 {
                        Text(verbatim: fitted.more == 1 ? "1 more lift" : "\(fitted.more) more lifts")
                            .font(.topsetPicture(type))
                            .frame(height: height)
                    }
                }
            }
        }
    }

    private func row(_ line: SharedWorkout.Line, height: CGFloat, type: CGFloat) -> some View {
        HStack(spacing: Space.s2) {
            Text(verbatim: line.name).font(.topsetPicture(type)).minimumScaleFactor(0.6)
            if line.isBest { ShareCardTag() }
            Spacer(minLength: Space.s2)
            Text(verbatim: weights ? line.figure : line.figureWithoutWeights)
                .font(.topsetPicture(type + 1, .bold))
                .fixedSize()
        }
        .frame(height: height)
    }
}
