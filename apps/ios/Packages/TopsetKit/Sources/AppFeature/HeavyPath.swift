import Store

/// The calls that most of a freeze was spent in, told from many looks at the main thread. One look is luck: the code
/// it catches may have run for a moment.
nonisolated struct HeavyPath: Equatable {
    /// By where each goes on, outermost first.
    let calls: [UInt]
    /// How many of the looks found the thread there, from 0 to 1.
    let share: Double

    /// A path in fewer of the looks than this explains little of the freeze.
    static let least = 0.2

    /// The heaviest paths, heaviest first, each as deep as it stays heavy, and none a part of another.
    ///
    /// - Parameter looks: the calls of each look, outermost first.
    static func among(_ looks: [[UInt]], most: Int = 3) -> [HeavyPath] {
        let looks = looks.filter { !$0.isEmpty }
        let least = max(1, Int((Double(looks.count) * least).rounded(.up)))
        var left = looks
        var paths: [HeavyPath] = []
        while paths.count < most, left.count >= least {
            var calls: [UInt] = []
            var here = left
            while let next = heaviest(at: calls.count, of: here), next.looks.count >= least {
                calls.append(next.call)
                here = next.looks
            }
            guard !calls.isEmpty, !paths.contains(where: { $0.calls.starts(with: calls) }) else { break }
            paths.append(HeavyPath(calls: calls, share: Double(here.count) / Double(looks.count)))
            left.removeAll { $0.starts(with: calls) }
        }
        return paths
    }

    private static func heaviest(at depth: Int, of looks: [[UInt]]) -> (call: UInt, looks: [[UInt]])? {
        Dictionary(grouping: looks.lazy.filter { $0.count > depth }) { $0[depth] }
            .max { ($0.value.count, $1.key) < ($1.value.count, $0.key) }
            .map { ($0.key, $0.value) }
    }
}
