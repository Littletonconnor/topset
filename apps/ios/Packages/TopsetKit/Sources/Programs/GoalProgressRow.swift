import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// How one goal is going: the lift and its status, the set it could do now
/// against the goal set, and for a barbell lift the bar itself, with the
/// plates still to add outlined.
struct GoalProgressRow: View {
    let line: WeeklyCheckIn.GoalLine

    static let drawing: CGFloat = 40

    var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(line.exerciseID, size: Self.drawing)
            VStack(alignment: .leading, spacing: Space.s1) {
                SideBySide(alignment: .firstTextBaseline) {
                    Text(verbatim: line.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                } trailing: {
                    if let status = line.progress?.status {
                        Text(verbatim: CheckInText.status(status)).font(.topsetFootnote.weight(.semibold))
                            .foregroundStyle(Self.colour(status))
                    }
                }
                if let progress = line.progress {
                    SideBySide(alignment: .firstTextBaseline) {
                        Text("\(CheckInText.set(progress.now)) now")
                    } trailing: {
                        Text("Goal \(CheckInText.set(line.goal))")
                    }
                    .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                    if let bar = Self.bar(line) {
                        FrontBar(plates: bar.now, toGo: bar.toGo).frame(height: 40).padding(.top, Space.s1)
                    }
                } else {
                    Text("Goal \(CheckInText.set(line.goal)) · log a set to start")
                        .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                }
            }
        }
        .multilineTextAlignment(.leading)
        .padding(.vertical, Space.s3)
        .accessibilityElement(children: .combine)
    }

    /// The plates on each side for the set now, and the ones the goal still adds. Nil for a lift with no straight bar.
    static func bar(_ line: WeeklyCheckIn.GoalLine) -> (now: [WeightPlate], toGo: [WeightPlate])? {
        guard let now = line.progress?.now.loadLb, Catalog.exercise(line.exerciseID)?.usesStraightBar == true else {
            return nil
        }
        let isMetric = WeightUnit.current == .kilograms
        return (
            NearestPlates.side(now).map { WeightPlate($0, metric: isMetric) },
            NearestPlates.toGo(from: now, to: line.goal.loadLb).map { WeightPlate($0, metric: isMetric) }
        )
    }

    /// Green when reached or ahead, orange when behind or stuck, quiet otherwise.
    static func colour(_ status: GoalStatus) -> Color {
        switch status {
        case .reached, .ahead: Palette.statusUp
        case .behind, .flat: Palette.attention
        case .onPace: Palette.ink2
        }
    }
}
