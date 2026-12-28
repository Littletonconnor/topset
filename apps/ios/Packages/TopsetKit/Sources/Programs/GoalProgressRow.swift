import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One goal: the lift and the set to hit, for a barbell lift the bar with the
/// plates still to add outlined, then what is left and how it is going.
struct GoalProgressRow: View {
    let exerciseID: String
    let name: String
    let goal: GoalSet?
    let progress: BlockGoalProgress?
    /// On pace, behind or hit; nil while it is too early to say.
    let status: GoalStatus?
    let hitOn: Date?
    /// What stands in for the numbers while there are none.
    let waiting: String

    static let drawing: CGFloat = 40

    init(_ line: WeeklyCheckIn.GoalLine) {
        exerciseID = line.exerciseID
        name = line.name
        goal = line.goal
        progress = line.progress
        status = line.progress?.status
        hitOn = line.hitOn
        waiting = String(localized: "Counts from your first workout")
    }

    init(_ goal: ProgramGoal) {
        exerciseID = goal.exerciseID
        name = goal.name
        self.goal = goal.current
        progress = goal.progress
        status = goal.status
        hitOn = goal.hitOn
        waiting =
            goal.current != nil
            ? String(localized: "Counts from your first workout")
            : goal.offer != nil
                ? String(localized: "Tap to set one") : String(localized: "Goal set after your first workout")
    }

    var body: some View {
        HStack(alignment: progress == nil ? .center : .top, spacing: Space.s3) {
            ExerciseIcon(exerciseID, size: Self.drawing)
            VStack(alignment: .leading, spacing: Space.s1) {
                SideBySide(alignment: .firstTextBaseline) {
                    Text(verbatim: name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                } trailing: {
                    if let goal {
                        Text(verbatim: CheckInText.set(goal)).font(.topsetHeadline).monospacedDigit()
                            .foregroundStyle(Palette.ink)
                    }
                }
                if let progress {
                    if let bar = Self.bar(exerciseID, progress: progress, goal: goal) {
                        FrontBar(plates: bar.now, toGo: bar.toGo).frame(height: 40).padding(.vertical, Space.s1)
                    }
                    SideBySide(alignment: .firstTextBaseline) {
                        Text(verbatim: GoalText.left(progress, hitOn: hitOn)).foregroundStyle(Palette.ink2)
                    } trailing: {
                        if let status {
                            Text(verbatim: GoalText.status(status)).fontWeight(.semibold)
                                .foregroundStyle(Self.colour(status))
                        }
                    }
                    .font(.topsetFootnote).monospacedDigit()
                } else {
                    Text(verbatim: waiting).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
        }
        .multilineTextAlignment(.leading)
        .padding(.vertical, Space.s3)
        .accessibilityElement(children: .combine)
    }

    /// The plates on each side for the set now, and the ones the goal still adds. Nil for a lift with no straight bar.
    static func bar(_ exerciseID: String, progress: BlockGoalProgress, goal: GoalSet?) -> (
        now: [WeightPlate], toGo: [WeightPlate]
    )? {
        guard let goal, Catalog.exercise(exerciseID)?.usesStraightBar == true else { return nil }
        let isMetric = WeightUnit.current == .kilograms
        let now = progress.now.loadLb
        return (
            NearestPlates.side(now).map { WeightPlate($0, metric: isMetric) },
            NearestPlates.toGo(from: now, to: goal.loadLb).map { WeightPlate($0, metric: isMetric) }
        )
    }

    /// Green when hit, orange when behind, quiet otherwise.
    static func colour(_ status: GoalStatus) -> Color {
        switch status {
        case .reached: Palette.statusUp
        case .behind, .flat: Palette.attention
        case .ahead, .onPace: Palette.ink2
        }
    }
}
