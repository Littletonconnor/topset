/// The rows a new exercise starts with, so the common case is one tap per set.
public enum Prefill {
    public struct Row: Hashable, Sendable {
        public var type: SetType
        public var loadLb: Double?
        public var reps: Int?

        public init(type: SetType, loadLb: Double?, reps: Int?) {
            self.type = type
            self.loadLb = loadLb
            self.reps = reps
        }
    }

    /// Working sets for the next exposure. At the same load as last time, each
    /// set starts from what that set hit, so beating it is one nudge away. At a
    /// new load, every set starts at the bottom of the range.
    ///
    /// - Parameters:
    ///   - sets: how many working sets to plan.
    ///   - reps: the prescription's rep range, if it has one.
    ///   - loadLb: the target load, or nil when the lifter picks it.
    ///   - last: the working sets of the last exposure, in order.
    public static func workingSets(sets: Int, reps: Bounds?, loadLb: Double?, last: [SetInput]) -> [Row] {
        let lastWork = last.filter { $0.type != .warmup }
        let sameLoad = loadLb != nil && lastWork.first?.loadLb == loadLb
        let floor = reps.map { Int($0.min) }
        return (0..<max(sets, 1)).map { index in
            let previous = index < lastWork.count ? lastWork[index].reps : lastWork.last?.reps
            let start = sameLoad ? (previous ?? floor) : (floor ?? previous)
            return Row(type: .working, loadLb: loadLb, reps: start)
        }
    }

    /// The row "Add set" appends: a copy of the last row, or an empty working set.
    public static func nextRow(after rows: [Row]) -> Row {
        guard var last = rows.last else { return Row(type: .working, loadLb: nil, reps: nil) }
        last.type = last.type == .warmup ? .warmup : .working
        return last
    }

    /// "185 × 8, 8, 7 @ 9": last time's working sets, for the exercise
    /// subtitle. When the weight changed, each weight leads its own run:
    /// "240 × 4 · 235 × 4, 4, 4".
    public static func lastTimeText(_ sets: [SetInput]) -> String? {
        let work = sets.filter { $0.type != .warmup && $0.reps != nil }
        guard work.first?.loadLb != nil else { return nil }
        var runs: [(loadLb: Double?, reps: [Int])] = []
        for set in work {
            guard let reps = set.reps else { continue }
            if let last = runs.last, last.loadLb == set.loadLb {
                runs[runs.count - 1].reps.append(reps)
            } else {
                runs.append((set.loadLb, [reps]))
            }
        }
        let text = runs.map { run in
            let reps = run.reps.map(String.init).joined(separator: ", ")
            return run.loadLb.map { "\(poundsText($0)) × \(reps)" } ?? reps
        }
        let hardest = work.compactMap { $0.rpe.flatMap(RPE.whole) }.max().map { " @ \(decimalText($0))" } ?? ""
        return text.joined(separator: " · ") + hardest
    }
}
