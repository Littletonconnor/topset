/// New plates landing on their stacks, one after another from the first week
/// on, all of them within one change.
nonisolated struct StackLanding {
    /// The plates on each stack before and now.
    let before: [Int]
    let done: [Int]
    /// From 0 to 1.
    let progress: Double

    /// The share of the whole change one plate falls for.
    private static let fall = 0.4

    /// How high a plate still is over its place, from 1 before it falls to 0 at rest.
    ///
    /// - Parameters:
    ///   - week: 1 for the first stack.
    ///   - place: 0 at the foot.
    func height(week: Int, place: Int) -> Double {
        guard progress < 1 else { return 0 }
        let kept = { (stack: Int) -> Int in min(before.indices.contains(stack) ? before[stack] : 0, done[stack]) }
        guard done.indices.contains(week - 1), place >= kept(week - 1) else { return 0 }
        let new = done.indices.map { done[$0] - kept($0) }
        let order = new.prefix(week - 1).reduce(0, +) + place - kept(week - 1)
        let start = Double(order) / Double(max(new.reduce(0, +) - 1, 1)) * (1 - Self.fall)
        return LoadChange.height(falling: min(1, max(0, (progress - start) / Self.fall)))
    }

    /// How many of a stack's plates are down, the one falling counted for as far as it has come.
    func resting(on week: Int) -> Double {
        guard done.indices.contains(week - 1) else { return 0 }
        return (0..<max(done[week - 1], 0)).reduce(0) { $0 + 1 - height(week: week, place: $1) }
    }
}
