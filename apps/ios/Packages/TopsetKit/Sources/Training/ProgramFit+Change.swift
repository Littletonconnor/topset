extension ProgramFit {
    /// What a row's fix does to the program, for the button that does it.
    /// Days and lifts are named by their place in the input.
    public enum Change: Hashable, Sendable {
        /// A group's weekly sets, up or down.
        case sets(MuscleGroup, by: Int)
        /// Fewer sets on one day.
        case trim(day: Int, by: Int)
        /// A day on another weekday.
        case move(day: Int, to: String)
        /// Another lift in this one's place.
        case swap(day: Int, exercise: Int)
        /// More weekly sets for a muscle being brought up.
        case bringUp(Muscle, by: Int)
        /// A muscle's lift to the top of a day.
        case first(Muscle, day: Int)
    }

    /// The change `row` asks for; nil when it asks for none, or for one only the
    /// lifter can choose, like which day to drop.
    public static func change(for row: Row, in input: Input) -> Change? {
        guard row.status == .fix else { return nil }
        switch row.check {
        case .days: return moveChange(input)
        case .time:
            guard let limit = input.lifter.sessionMinutes, let worst = longest(input, over: limit),
                let day = input.days.firstIndex(of: worst)
            else { return nil }
            return trim(worst, to: limit).map { .trim(day: day, by: $0) }
        case .kit: return swapChange(input, where: \.isRemoved) ?? swapChange(input) { !$0.isInGym }
        case .limit:
            guard let limit = input.lifter.constraints.first(where: { capitalized($0.area) == row.title }),
                let rule = LimitRules.rule(area: limit.area, note: limit.note)
            else { return nil }
            return swapChange(input) { $0.movementPattern.map(rule.patterns.contains) ?? false }
        case .volume:
            return offBand(input).first.map { off in
                let gap = Int(off.gap.rounded(.up))
                return .sets(off.group, by: off.under ? gap : -gap)
            }
        case .focus: return focusChange(row, input)
        case .newLifts: return nil
        }
    }

    /// The day off the lifter's week, or the second of two on one day, to their first free day.
    private static func moveChange(_ input: Input) -> Change? {
        guard input.schedule == "set_days" else { return nil }
        let mine = input.lifter.weekdays
        guard mine.isEmpty || input.days.count <= mine.count else { return nil }
        let used = input.days.compactMap(\.weekday)
        guard let free = (mine.isEmpty ? weekdays : mine).first(where: { !used.contains($0) }) else { return nil }
        var seen: Set<String> = []
        for (index, day) in input.days.enumerated() {
            if let weekday = day.weekday, !seen.insert(weekday).inserted { return .move(day: index, to: free) }
        }
        let off = input.days.firstIndex { $0.weekday.map { !mine.contains($0) } ?? false }
        return off.map { .move(day: $0, to: free) }
    }

    private static func swapChange(_ input: Input, where needsSwap: (Exercise) -> Bool) -> Change? {
        for (index, day) in input.days.enumerated() {
            if let exercise = day.exercises.firstIndex(where: needsSwap) {
                return .swap(day: index, exercise: exercise)
            }
        }
        return nil
    }

    private static func focusChange(_ row: Row, _ input: Input) -> Change? {
        guard let muscle = input.focus.first(where: { muscleName($0.rawValue) == row.title }) else { return nil }
        let sets = setsPerMuscle(input).muscles[muscle] ?? 0
        let floor = focusFloor[input.lifter.experience] ?? 12
        let day = input.days.firstIndex { day in
            day.exercises.contains { $0.primaryMuscles.contains(muscle.rawValue) }
        }
        guard sets > 0, let day else { return nil }
        return sets < floor
            ? .bringUp(muscle, by: Int((floor - sets).rounded(.up))) : .first(muscle, day: day)
    }
}
