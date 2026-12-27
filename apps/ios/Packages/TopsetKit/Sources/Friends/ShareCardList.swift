import DesignSystem
import Store
import SwiftUI

/// A workout on a shared picture: its name, its figures, then a row for each
/// lift with its drawing and top set. Up to four lifts give the set a line of
/// its own (five on a story); more take one line each, in the largest type
/// every row fits.
struct ShareCardList: View {
    let workout: SharedWorkout
    let size: ShareCard.Size
    let weights: Bool

    /// Rows a picture holds; one more lift than that turns the last row into "2 more lifts".
    static func rows(_ size: ShareCard.Size) -> Int { size == .square ? 6 : 10 }
    /// The type a one-line row can take, largest first.
    private static let typeSizes: [CGFloat] = [17.5, 16.5, 15.5, 14.5, 13.5, 12.5]
    /// The most lifts with room for a line under their name.
    static func roomyRows(_ size: ShareCard.Size) -> Int { size == .square ? 4 : 5 }

    /// The lifts a picture shows, and how many it leaves for "2 more lifts".
    static func fitted(_ lines: [SharedWorkout.Line], in size: ShareCard.Size) -> (
        shown: [SharedWorkout.Line], more: Int
    ) {
        let rows = rows(size)
        guard lines.count > rows else { return (lines, 0) }
        return (Array(lines.prefix(rows - 1)), lines.count - rows + 1)
    }

    /// One row's height when `count` of them share the picture.
    static func rowHeight(_ count: Int, in size: ShareCard.Size) -> CGFloat {
        let (room, tallest): (CGFloat, CGFloat) = size == .square ? (194, 50) : (336, 72)
        return min(room / CGFloat(max(count, 1)), tallest)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: workout.name)
                .font(.topsetPicture(34, .bold))
                .tracking(-0.9)
                .minimumScaleFactor(0.5)
                .frame(height: 38)
            Text(verbatim: workout.detail)
                .font(.topsetPicture(17))
                .foregroundStyle(Palette.ink2)
                .minimumScaleFactor(0.7)
                .padding(.top, 3)
            lifts.padding(.top, size == .square ? 14 : 28)
        }
    }

    @ViewBuilder
    private var lifts: some View {
        let fitted = Self.fitted(workout.lines, in: size)
        let height = Self.rowHeight(fitted.shown.count + (fitted.more > 0 ? 1 : 0), in: size)
        if workout.lines.count <= Self.roomyRows(size) {
            VStack(spacing: 0) {
                ForEach(fitted.shown, id: \.exerciseID) { roomy($0, height: height) }
            }
        } else {
            ViewThatFits(in: .horizontal) {
                ForEach(Self.typeSizes, id: \.self) { type in
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(fitted.shown, id: \.exerciseID) { tight($0, height: height, type: type) }
                        if fitted.more > 0 {
                            Text(verbatim: fitted.more == 1 ? "1 more lift" : "\(fitted.more) more lifts")
                                .font(.topsetPicture(type))
                                .foregroundStyle(Palette.ink2)
                                .frame(height: height)
                        }
                    }
                }
            }
        }
    }

    private func figure(_ line: SharedWorkout.Line) -> String { weights ? line.figure : line.figureWithoutWeights }

    private func roomy(_ line: SharedWorkout.Line, height: CGFloat) -> some View {
        HStack(spacing: 14) {
            ExerciseIcon(line.exerciseID, size: min(size == .square ? 46 : 58, height - 3))
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: line.name)
                    .font(.topsetPicture(size == .square ? 14 : 16))
                    .foregroundStyle(Palette.ink2)
                Text(verbatim: figure(line)).font(.topsetPicture(size == .square ? 20 : 25, .bold)).tracking(-0.4)
            }
            .minimumScaleFactor(0.6)
            Spacer(minLength: 0)
            if line.isBest { ShareCardTag() }
        }
        .frame(height: height)
    }

    private func tight(_ line: SharedWorkout.Line, height: CGFloat, type: CGFloat) -> some View {
        HStack(spacing: Space.s2) {
            ExerciseIcon(line.exerciseID, size: min(34, height - 3))
            Text(verbatim: line.name).font(.topsetPicture(type)).minimumScaleFactor(0.6)
            if line.isBest { ShareCardTag() }
            Spacer(minLength: Space.s2)
            Text(verbatim: figure(line)).font(.topsetPicture(type + 1, .bold)).fixedSize()
        }
        .frame(height: height)
    }
}

#Preview {
    ShareCard(
        moment: .workout(
            SharedWorkout(
                name: "Upper A", day: "Thursday, December 24", detail: "65 min · 13 sets · 1 PR",
                lines: ["barbell-bench-press", "barbell-row", "lat-pulldown"].map {
                    SharedWorkout.Line(
                        exerciseID: $0, name: "Lift", set: "", figure: "8 reps", figureWithoutWeights: "4 sets",
                        isBest: $0 == "barbell-row")
                })),
        name: "Sam")
}
