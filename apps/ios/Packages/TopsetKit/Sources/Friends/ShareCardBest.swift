import DesignSystem
import Store
import SwiftUI

/// One PR on a shared picture: the lift, its weight as the one big number, the
/// reps, and the lift's drawing.
struct ShareCardBest: View {
    let best: SharedBest
    let size: ShareCard.Size
    let weights: Bool

    private var figure: SharedBest.Figure { weights ? best.figure : best.figureWithoutWeights }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ShareCardTag(large: true)
            Text(verbatim: best.name)
                .font(.topsetPicture(24, .semibold))
                .minimumScaleFactor(0.6)
                .padding(.top, Space.s3)
            Text(verbatim: figure.number)
                .font(.topsetPicture(size == .square ? 88 : 104, .bold))
                .tracking(-4)
                .minimumScaleFactor(0.5)
                .frame(height: size == .square ? 90 : 106)
            Text(verbatim: figure.measure).font(.topsetPicture(26, .semibold))
            if size == .story {
                ExerciseIcon(best.exerciseID, size: 200)
                    .frame(maxWidth: .infinity)
                    .padding(.top, Space.s6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay(alignment: .bottomTrailing) {
            // A long number, such as 102.5, reaches over the drawing, so the drawing gives way.
            if size == .square {
                ExerciseIcon(best.exerciseID, size: figure.number.count > 3 ? 120 : 168).offset(x: 20)
            }
        }
    }
}
