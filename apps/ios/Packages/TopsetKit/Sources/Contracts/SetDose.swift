/// One working set of a lift whose sets go at different weights, as SetDose in
/// packages/schema/src/setDose.ts: its reps, and its weight as a percent of the
/// max or in pounds, whichever the lift's target is.
public struct SetDose: Hashable, Sendable, Codable {
    public var reps: WireRange
    public var pct: Double?
    public var loadLb: Double?

    public init(reps: WireRange, pct: Double? = nil, loadLb: Double? = nil) {
        self.reps = reps
        self.pct = pct
        self.loadLb = loadLb
    }

    enum CodingKeys: String, CodingKey {
        case reps, pct
        case loadLb = "load_lb"
    }

    fileprivate var weight: Double { pct ?? loadLb ?? 0 }
}

extension Prescription {
    /// Whether each set has a weight and reps of its own.
    public var isSetBySet: Bool { !bySet.isEmpty }

    /// The prescription with sets, reps and target as its heaviest set has them
    /// (the later one when two weigh the same), so whatever reads one weight per lift reads that one.
    public func ledByHeaviest() -> Prescription {
        guard let last = bySet.last else { return self }
        let top = bySet.reversed().reduce(last) { $1.weight > $0.weight ? $1 : $0 }
        var slot = self
        slot.sets = bySet.count
        slot.reps = top.reps
        switch target {
        case .percentOfE1RM(let pct, let max): slot.target = .percentOfE1RM(top.pct ?? pct, maxLb: max)
        case .load(let lb): slot.target = .load(lb: top.loadLb ?? lb)
        case .rpe, .bodyweight, .time, .distance, .assisted: break
        }
        return slot
    }

    /// The prescription after an edit to `old`: one that changes sets, reps, style or
    /// weight, and not each set, makes every set the same.
    func settledSets(from old: Prescription) -> Prescription {
        guard bySet == old.bySet, setsMoved(from: old) else { return ledByHeaviest() }
        var slot = self
        slot.bySet = []
        return slot
    }

    /// Whether an edit to `old` changed what its sets are written from. The max they are a percent of moves without them.
    func setsMoved(from old: Prescription) -> Bool {
        sets != old.sets || reps != old.reps || scheme != old.scheme || bySet != old.bySet
            || target.withoutMax != old.target.withoutMax
    }
}

extension LoadTarget {
    fileprivate var withoutMax: LoadTarget {
        if case .percentOfE1RM(let pct, _) = self { return .percentOfE1RM(pct) }
        return self
    }
}
