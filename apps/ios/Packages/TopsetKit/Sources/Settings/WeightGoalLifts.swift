import DesignSystem
import Store
import SwiftUI
import Training

/// What a weight goal means for the lifter's lifts: the ones held while losing, or that they should climb.
struct WeightGoalLifts: View {
    let goal: WeightGoal
    let held: [HeldLift]

    var body: some View {
        if goal.direction == .lose {
            if !held.isEmpty {
                TitledSection("Holding your strength") {
                    PageRows {
                        ForEach(held) { heldRow($0) }
                    }
                    Text(
                        "While you lose weight, the same weights for the same reps mean you’re keeping your muscle. Your sets stay as they are."
                    )
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .padding(.horizontal, Space.s1)
                }
            }
        } else {
            TitledSection("What it means for your lifts") {
                PageRows {
                    if goal.direction == .gain {
                        PageWords(title: "Your lifts should climb", detail: "A lift stuck for 3 weeks gets looked at")
                    } else {
                        PageWords(title: "Your lifts still climb", detail: "More slowly than when you gain")
                    }
                }
            }
        }
    }

    private func heldRow(_ held: HeldLift) -> some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(held.lift.exerciseID, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: Catalog.name(held.lift.exerciseID)).foregroundStyle(Palette.ink)
                Text(verbatim: held.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s2)
            if held.isHeld {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.onAccent, Palette.accent)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
