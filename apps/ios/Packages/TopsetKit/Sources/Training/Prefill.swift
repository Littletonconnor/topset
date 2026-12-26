/// The rows a new exercise starts with, so the common case is one tap per set.
public enum Prefill {
    public struct Row: Hashable, Sendable {
        public var type: SetType
        public var loadLb: Double?
        public var reps: Int?
        /// Seconds, for holds and cardio.
        public var durationS: Double?
        /// Metres, for carries and cardio.
        public var distanceM: Double?

        public init(type: SetType, loadLb: Double?, reps: Int?, durationS: Double? = nil, distanceM: Double? = nil) {
            self.type = type
            self.loadLb = loadLb
            self.reps = reps
            self.durationS = durationS
            self.distanceM = distanceM
        }
    }

    /// What the working sets of the next exposure are planned from.
    public struct Plan {
        /// How many working sets.
        var sets: Int
        /// The prescription's rep range, if it has one.
        var reps: Bounds?
        /// The target load, or nil when the lifter picks it.
        var loadLb: Double?
        /// The sets that differ from the rest.
        var climb: Climb

        public init(sets: Int, reps: Bounds?, loadLb: Double?, climb: Climb = Climb()) {
            self.sets = sets
            self.reps = reps
            self.loadLb = loadLb
            self.climb = climb
        }
    }

    /// Working sets for the next exposure. At the same load as last time, each
    /// set starts from what that set hit, so beating it is one nudge away, but
    /// always inside today's range, the one written beside it: a set that fell
    /// short aims for the bottom, and one that went past stops at the top. At
    /// a new load, every set starts at the bottom of the range. On a lift that
    /// climbs one set at a time, the first sets take their own load and reps,
    /// and the set to add a rep to starts one past what it hit.
    ///
    /// - Parameter last: the working sets of the last exposure, in order.
    public static func workingSets(_ plan: Plan, last: [SetInput]) -> [Row] {
        let lastWork = last.filter { $0.type != .warmup && !$0.type.isPart }
        return (0..<max(plan.sets, 1)).map { index in
            let first = plan.climb.firstSets.flatMap { index < $0.sets ? $0 : nil }
            let load = first?.loadLb ?? plan.loadLb
            let range = first?.reps ?? plan.reps
            let before = index < lastWork.count ? lastWork[index] : lastWork.last
            let hit = load.flatMap { repsHit(at: $0, by: before, among: lastWork) }
            if let hit, index == plan.climb.oneMore {
                return Row(type: .working, loadLb: load, reps: max(hit + 1, range.map { Int($0.min) } ?? 0))
            }
            let start = hit ?? range.map { Int($0.min) } ?? before?.reps
            return Row(type: .working, loadLb: load, reps: start.map { inside(range, $0) })
        }
    }

    /// What a set hit at this load last time. A set done at another load goes
    /// by the first one at this load, and by its own reps when it was lighter
    /// and got fewer. Nil when no set had this load.
    private static func repsHit(at load: Double, by set: SetInput?, among sets: [SetInput]) -> Int? {
        guard let first = sets.first(where: { ($0.loadLb ?? 0) == load }) else { return nil }
        guard let set, let reps = set.reps else { return first.reps }
        let own = set.loadLb ?? 0
        if own == load { return reps }
        return own < load ? min(reps, first.reps ?? reps) : first.reps
    }

    /// Reps moved to the nearest end of the range when they fall outside it.
    private static func inside(_ range: Bounds?, _ reps: Int) -> Int {
        guard let range else { return reps }
        return min(max(reps, Int(range.min)), Int(range.max))
    }

    /// A top set and its back-offs: every row after the first drops to the
    /// top set's load less `pct` percent, through `snap` to a load the gym
    /// can make. Rows with no load stay as they are.
    public static func backOffs(_ rows: [Row], pct: Int, snap: (Double) -> Double) -> [Row] {
        guard let top = rows.first?.loadLb else { return rows }
        let lighter = snap(top * Double(100 - pct) / 100)
        return rows.enumerated().map { index, row in
            guard index > 0, row.loadLb != nil else { return row }
            var backOff = row
            backOff.loadLb = lighter
            return backOff
        }
    }

    /// Working sets for a hold, carry or piece of cardio: each starts at the
    /// bottom of the time and distance to aim for, at the target load.
    public static func measuredSets(sets: Int, loadLb: Double?, measure: MeasureRange) -> [Row] {
        let row = Row(
            type: .working, loadLb: loadLb, reps: nil, durationS: measure.startSeconds, distanceM: measure.startMetres)
        return Array(repeating: row, count: max(sets, 1))
    }

    /// The row "Add set" appends: a copy of the last row, or an empty working
    /// set, with its reps kept inside the range.
    public static func nextRow(after rows: [Row], reps: Bounds? = nil) -> Row {
        guard var last = rows.last else { return Row(type: .working, loadLb: nil, reps: nil) }
        last.type = last.type == .warmup ? .warmup : .working
        if last.type == .working { last.reps = last.reps.map { inside(reps, $0) } }
        return last
    }

    /// "185 × 8, 8, 7 @ 9": last time's working sets, for the exercise
    /// subtitle. When the weight changed, each weight leads its own run:
    /// "240 × 4 · 235 × 4, 4, 4". Reps left stand apart from the reps: "185 × 8, 8, 7 · 1 left".
    public static func lastTimeText(_ sets: [SetInput], effort: EffortScale = .current) -> String? {
        let work = sets.filter { $0.type != .warmup && !$0.type.isPart && $0.reps != nil }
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
            return run.loadLb.map { "\(loadText($0)) × \(reps)" } ?? reps
        }
        let hardest = work.compactMap { $0.rpe.flatMap(RPE.whole) }.max().map {
            effort == .rpe ? effort.after($0) : " · \(effort.rated($0))"
        }
        return text.joined(separator: " · ") + (hardest ?? "")
    }

    /// Last time's working sets in their own columns: "0:45, 0:50" for a
    /// hold, "70 × 40 yd, 70 × 40 yd" for a carry, "500 m in 1:58" for a
    /// rower. Lifts read as `lastTimeText(_:)` does.
    public static func lastTimeText(_ sets: [SetInput], columns: SetColumns) -> String? {
        guard columns.hasTime || columns.hasDistance else { return lastTimeText(sets) }
        let figures = sets.filter { $0.type != .warmup && !$0.type.isPart }.map { columns.figure(of: $0) }.filter {
            !$0.isEmpty
        }
        return figures.isEmpty ? nil : figures.joined(separator: ", ")
    }
}
