import Foundation

/// The slots Build it for me fills and the splits it lays them out in.
extension ProgramBuilder {
    /// One day of a split: its name and the slots it fills, in order.
    struct Template {
        let name: String
        let roles: [Role]

        /// The slots a limit leaves something for, so a muscle's sets are
        /// shared out over the lifts that will be there.
        func within(_ input: Input) -> Template {
            guard !input.avoid.isEmpty else { return self }
            return Template(
                name: name,
                roles: roles.filter { ProgramBuilder.pick($0, equipment: input.equipment, avoid: input.avoid) != nil })
        }
    }

    /// The first candidate the gym can load that keeps to the lifter's limits,
    /// one they already log before the rest. Nil when none does.
    static func pick(
        _ role: Role, equipment: Set<GymEquipment>, familiar: Set<String> = [], avoid: Set<String> = []
    ) -> CatalogExercise? {
        let loadable = role.candidates.compactMap { Catalog.exercise($0) }.filter { exercise in
            canLoad(exercise, with: equipment) && !(exercise.movementPattern.map(avoid.contains) ?? false)
        }
        return loadable.first { familiar.contains($0.id) } ?? loadable.first
    }

    /// What a slot trains, with the exercises that can fill it, best first.
    enum Role: CaseIterable {
        case squat, hinge, lunge, quadIsolation, hamstringIsolation
        case press, inclinePress, overheadPress, row, pulldown, chestFly
        case lateralRaise, rearDelt, biceps, triceps, calves

        var candidates: [String] {
            switch self {
            case .squat: ["back-squat", "hack-squat", "leg-press", "goblet-squat", "bodyweight-squat"]
            case .hinge: ["romanian-deadlift", "dumbbell-romanian-deadlift", "single-leg-romanian-deadlift"]
            case .lunge:
                ["bulgarian-split-squat", "dumbbell-split-squat", "barbell-split-squat", "bodyweight-split-squat"]
            case .quadIsolation: ["leg-extension", "front-foot-elevated-split-squat", "bodyweight-lunge"]
            case .hamstringIsolation:
                ["seated-leg-curl", "lying-leg-curl", "nordic-hamstring-curl", "dumbbell-romanian-deadlift"]
            case .press: ["barbell-bench-press", "dumbbell-bench-press", "push-up"]
            case .inclinePress: ["incline-dumbbell-bench-press", "incline-barbell-bench-press", "incline-push-up"]
            case .overheadPress: ["overhead-press", "seated-dumbbell-shoulder-press", "pike-push-up"]
            case .row:
                [
                    "chest-supported-dumbbell-row", "seated-cable-row", "barbell-row", "single-arm-dumbbell-row",
                    "inverted-row", "band-row",
                ]
            case .pulldown: ["lat-pulldown", "pull-up", "band-assisted-pull-up", "band-lat-pulldown"]
            case .chestFly: ["cable-fly", "pec-deck", "band-chest-fly"]
            case .lateralRaise: ["cable-lateral-raise", "dumbbell-lateral-raise", "band-lateral-raise"]
            case .rearDelt: ["reverse-pec-deck", "face-pull", "chest-supported-reverse-fly", "band-pull-apart"]
            case .biceps: ["incline-dumbbell-curl", "cable-curl", "dumbbell-curl", "barbell-curl", "band-curl"]
            case .triceps:
                [
                    "overhead-cable-triceps-extension", "overhead-dumbbell-triceps-extension", "triceps-rope-pushdown",
                    "band-triceps-pushdown", "diamond-push-up",
                ]
            case .calves: ["standing-calf-raise", "seated-calf-raise", "dumbbell-calf-raise", "bodyweight-calf-raise"]
            }
        }

        /// The muscle the slot counts toward when sets are shared out.
        var muscle: String {
            switch self {
            case .squat, .lunge, .quadIsolation: "quads"
            case .hinge, .hamstringIsolation: "hamstrings"
            case .press, .inclinePress, .chestFly: "chest"
            case .row, .pulldown: "back"
            case .overheadPress: "front_delts"
            case .lateralRaise: "side_delts"
            case .rearDelt: "rear_delts"
            case .biceps: "biceps"
            case .triceps: "triceps"
            case .calves: "calves"
            }
        }

        /// Muscles that get indirect work from the big lifts, so they start lower.
        var isSmall: Bool { [Role.overheadPress, .rearDelt, .biceps, .triceps].contains(self) }
    }

    /// The split for a number of training days.
    static func templates(days: Int) -> [Template] {
        let upperA = Template(
            name: "Upper A", roles: [.press, .row, .overheadPress, .pulldown, .lateralRaise, .triceps])
        let lowerA = Template(name: "Lower A", roles: [.squat, .hamstringIsolation, .lunge, .calves])
        let upperB = Template(
            name: "Upper B", roles: [.inclinePress, .pulldown, .row, .lateralRaise, .rearDelt, .biceps])
        let lowerB = Template(name: "Lower B", roles: [.hinge, .quadIsolation, .hamstringIsolation, .calves])
        switch days {
        case 1:
            return [
                Template(
                    name: "Full Body",
                    roles: [.squat, .press, .row, .hinge, .pulldown, .lateralRaise, .biceps, .triceps])
            ]
        case 2:
            return [
                Template(
                    name: "Full Body A",
                    roles: [.squat, .press, .pulldown, .hamstringIsolation, .lateralRaise, .triceps]),
                Template(
                    name: "Full Body B",
                    roles: [.hinge, .inclinePress, .row, .lunge, .lateralRaise, .biceps, .calves]),
            ]
        case 3:
            return [
                Template(
                    name: "Full Body A", roles: [.squat, .press, .row, .hamstringIsolation, .lateralRaise, .triceps]),
                Template(
                    name: "Full Body B", roles: [.hinge, .overheadPress, .pulldown, .quadIsolation, .biceps, .calves]),
                Template(
                    name: "Full Body C", roles: [.lunge, .inclinePress, .row, .hamstringIsolation, .rearDelt]),
            ]
        case 4:
            return [upperA, lowerA, upperB, lowerB]
        case 5:
            return [
                upperA, lowerA, upperB, lowerB,
                Template(
                    name: "Full Body", roles: [.lunge, .press, .pulldown, .lateralRaise, .biceps, .triceps]),
            ]
        default:
            return [
                Template(name: "Push A", roles: [.press, .overheadPress, .chestFly, .lateralRaise, .triceps]),
                Template(name: "Pull A", roles: [.pulldown, .row, .rearDelt, .biceps]),
                Template(name: "Legs A", roles: [.squat, .hamstringIsolation, .quadIsolation, .calves]),
                Template(name: "Push B", roles: [.inclinePress, .chestFly, .lateralRaise, .triceps]),
                Template(name: "Pull B", roles: [.row, .pulldown, .rearDelt, .biceps]),
                Template(name: "Legs B", roles: [.hinge, .lunge, .quadIsolation, .calves]),
            ]
        }
    }

    static func splitName(_ days: Int) -> String {
        switch days {
        case 1...3: "Full Body · \(days) \(days == 1 ? "day" : "days")"
        case 4: "Upper/Lower"
        case 5: "Upper/Lower + Full Body"
        default: "Push/Pull/Legs"
        }
    }
}
