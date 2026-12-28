/// What the lifter is training for, from onboarding.
public enum Goal: String, Codable, Sendable, CaseIterable {
    case strength
    case muscle
    case general
}

/// How long they have been lifting, from onboarding.
public enum Experience: String, Codable, Sendable, CaseIterable {
    case new
    case intermediate
    case advanced
}

public enum Mechanic: String, Codable, Sendable {
    case compound
    case isolation
}

/// The plan for an exercise added to a workout that no program prescribes:
/// three sets in a rep range that suits the goal, at RPE 7–8, progressed by
/// double progression. Onboarding's goal and experience choose the range, so
/// the first workout already has sensible targets without an AI.
public enum StartingPlan {
    public static let sets = 3
    public static let rpe = Bounds(min: 7, max: 8)

    /// The rep range for a goal. Compound lifts sit lower than isolation work,
    /// and new lifters start two reps higher on compounds while they learn the
    /// movement.
    public static func reps(goal: Goal, experience: Experience, mechanic: Mechanic) -> Bounds {
        let base: Bounds =
            switch (goal, mechanic) {
            case (.strength, .compound): Bounds(min: 4, max: 6)
            case (.strength, .isolation): Bounds(min: 8, max: 12)
            case (.muscle, .compound): Bounds(min: 6, max: 10)
            case (.muscle, .isolation), (.general, .isolation): Bounds(min: 10, max: 15)
            case (.general, .compound): Bounds(min: 8, max: 12)
            }
        guard experience == .new, mechanic == .compound else { return base }
        return Bounds(min: base.min + 2, max: base.max + 2)
    }

    /// The prescription for an unplanned exercise, aimed at a load when one is known.
    public static func prescription(
        goal: Goal,
        experience: Experience,
        mechanic: Mechanic,
        loadLb: Double?
    ) -> PrescriptionInput {
        PrescriptionInput(
            sets: sets,
            reps: reps(goal: goal, experience: experience, mechanic: mechanic),
            rpe: rpe,
            target: loadLb.map { .load(lb: $0) } ?? .rpe
        )
    }

    /// "3 × 6–8": sets and reps as the voice writes them.
    public static func display(sets: Int, reps: Bounds?) -> String {
        guard let reps else { return sets == 1 ? "1 set" : "\(sets) sets" }
        return "\(sets) × \(range(reps))"
    }

    /// "6–8", or "5" when there is one number.
    public static func range(_ reps: Bounds) -> String {
        reps.min == reps.max ? decimalText(reps.min) : "\(decimalText(reps.min))–\(decimalText(reps.max))"
    }
}
