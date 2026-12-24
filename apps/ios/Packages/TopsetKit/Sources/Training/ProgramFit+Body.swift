// Ported from packages/training/src/fitBody.ts. Fixtures: fit.json.

extension ProgramFit {
    static func setsPerMuscle(_ input: Input) -> (muscles: [Muscle: Double], groups: [MuscleGroup: Double]) {
        var muscles: [Muscle: Double] = [:]
        var groups: [MuscleGroup: Double] = [:]
        for item in input.days.flatMap(\.exercises) {
            let credits = MuscleCredits(
                ExerciseInput(
                    id: item.id, primaryMuscles: item.primaryMuscles, secondaryMuscles: item.secondaryMuscles,
                    loadingType: .barbell, laterality: .bilateral, tracking: .weightReps))
            for (muscle, credit) in credits.muscles { muscles[muscle, default: 0] += credit * Double(item.sets) }
            for (group, credit) in credits.groups { groups[group, default: 0] += credit * Double(item.sets) }
        }
        return (muscles, groups)
    }

    static func setsWord(_ count: Double) -> String { "\(HouseText.sets(count)) \(count == 1 ? "set" : "sets")" }

    /// A group outside its band: by how much, and which way.
    struct OffBand {
        let group: MuscleGroup
        let sets: Double
        let gap: Double
        let under: Bool
    }

    /// Strength is built on fewer sets than growth, so a strength program under
    /// the bands still fits. It says which muscles are under all the same,
    /// since Today counts the week against the same bands.
    static func inRangeDetail(_ light: [MuscleGroup]) -> String {
        guard let first = light.first else { return "Every muscle in its range" }
        let name = capitalized(first.rawValue)
        let who =
            switch light.count {
            case 1: "\(name) is"
            case 2: "\(name) and \(light[1].rawValue) are"
            default: "\(light.count) muscles are"
            }
        return "Strength needs fewer sets. \(who) under the range for growth."
    }

    /// Every group outside its band, in MuscleGroup order.
    static func offBand(_ input: Input) -> [OffBand] {
        let groups = setsPerMuscle(input).groups
        return MuscleGroup.allCases.compactMap { group in
            let sets = groups[group] ?? 0
            guard let range = PeriodVolume.groupTargets[group] else { return nil }
            let floor = groupFloor(range, weeks: input.weeks, experience: input.lifter.experience)
            if sets < floor, input.goal != .strength {
                return OffBand(group: group, sets: sets, gap: floor - sets, under: true)
            }
            return sets > range.max ? OffBand(group: group, sets: sets, gap: sets - range.max, under: false) : nil
        }
    }

    static func volumeRow(_ input: Input) -> Row {
        let groups = setsPerMuscle(input).groups
        let off = offBand(input)
        guard let first = off.first, let range = PeriodVolume.groupTargets[first.group] else {
            let light = MuscleGroup.allCases.filter { group in
                guard let range = PeriodVolume.groupTargets[group] else { return false }
                return (groups[group] ?? 0)
                    < groupFloor(range, weeks: input.weeks, experience: input.lifter.experience)
            }
            return ok(.volume, "Sets per muscle", inRangeDetail(light))
        }
        let more = off.count > 1 ? " \(off.count - 1) more outside theirs." : ""
        let name = capitalized(first.group.rawValue)
        let word = first.under ? "under" : "over"
        let detail = "\(name) \(HouseText.sets(first.sets)), \(word) \(PeriodVolume.text(range)).\(more)"
        let change = "\(first.under ? "Add" : "Drop") \(setsWord(first.gap.rounded(.up))) of \(first.group.rawValue)"
        return fix(.volume, "Sets per muscle", detail, fix: change)
    }

    static func focusRows(_ input: Input) -> [Row] {
        let muscles = setsPerMuscle(input).muscles
        let floor = focusFloor[input.lifter.experience] ?? 12
        return input.focus.map { muscle in
            let title = muscleName(muscle.rawValue)
            let sets = muscles[muscle] ?? 0
            let trains = { (item: Exercise) in item.primaryMuscles.contains(muscle.rawValue) }
            guard sets > 0, let anyDay = input.days.first(where: { $0.exercises.contains(where: trains) }) else {
                return fix(.focus, title, "No lift for it yet", fix: "Add a lift for it")
            }
            if sets < floor {
                let detail = "\(setsWord(sets)) a week. \(HouseText.sets(floor)) or more brings it up."
                return fix(.focus, title, detail, fix: "Add \(setsWord((floor - sets).rounded(.up)))")
            }
            guard let early = input.days.first(where: { $0.exercises.prefix(focusEarly).contains(where: trains) })
            else {
                let move = "Move it first on \(anyDay.name)"
                return fix(.focus, title, "Comes late on every day it's trained", fix: move)
            }
            return ok(.focus, title, "\(setsWord(sets)) a week, early on \(early.name)")
        }
    }

    static func newLiftRow(_ input: Input) -> [Row] {
        guard input.newLifts > 0 else { return [] }
        let verb = input.newLifts == 1 ? "starts" : "start"
        let detail = "\(input.newLifts) \(verb) light while Topset finds the weight"
        return [Row(check: .newLifts, title: "New lifts", detail: detail, status: .note, fix: nil)]
    }
}
