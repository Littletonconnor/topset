import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One goal: the lift, what is left to add, the set to hit and how it is going. Tap it to change the goal.
struct GoalRow: View {
    static let drawing: CGFloat = 40
    static let inset = Space.s4 + drawing + Space.s3

    private let goal: ProgramGoal

    init(_ goal: ProgramGoal) {
        self.goal = goal
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(goal.exerciseID, size: Self.drawing)
            SideBySide {
                AnswerText(title: goal.name, detail: Self.detail(goal))
            } trailing: {
                VStack(alignment: .trailing, spacing: 2) {
                    if let set = goal.current {
                        Text(verbatim: CheckInText.set(set)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    }
                    if let status = goal.status {
                        Text(verbatim: GoalText.status(status)).font(.topsetFootnote.weight(.semibold))
                            .foregroundStyle(Self.colour(status))
                    }
                }
                .monospacedDigit()
            }
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    /// "10 lb to go", the day it was hit, or what comes first.
    static func detail(_ goal: ProgramGoal) -> String {
        if let progress = goal.progress { return GoalText.left(progress, hitOn: goal.hitOn) }
        if goal.current != nil { return String(localized: "Counts from your first workout") }
        return goal.offer != nil
            ? String(localized: "Tap to set one") : String(localized: "Goal set after your first workout")
    }

    /// Green when hit or on pace, orange when behind.
    static func colour(_ status: GoalStatus) -> Color {
        switch status {
        case .reached, .ahead, .onPace: Palette.statusUp
        case .behind, .flat: Palette.attention
        }
    }
}
