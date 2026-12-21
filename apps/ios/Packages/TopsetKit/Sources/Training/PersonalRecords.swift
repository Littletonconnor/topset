// Personal records, found as the history is walked oldest first. A record
// needs something to beat: the first exposure sets the bests and is never a
// PR. Ported from packages/training/src/prs.ts.

/// A record broken, in display order: e1RM, load, rep, volume.
public struct PRHit: Codable, Hashable, Sendable {
    public enum Kind: String, Codable, Sendable, CaseIterable, Comparable {
        case e1rm, load, rep, volume

        public static func < (lhs: Self, rhs: Self) -> Bool {
            allCases.firstIndex(of: lhs) ?? 0 < allCases.firstIndex(of: rhs) ?? 0
        }
    }

    public var kind: Kind
    public var value: Double
    /// "Est. max 382 (+6)", "New best load: 315", "New best reps: 185 × 9", "New best total: 12,400 lb".
    public var display: String
}

/// The bests so far for one lift, folded forward as the walk goes.
struct RunningBests {
    var e1rm: Double?
    var load: Double?
    var tonnage: Double?
    /// Most reps ever done at each load.
    var repsAtLoad: [Double: Int] = [:]

    struct Day {
        var e1rmLb: Double?
        var topLoadLb: Double?
        var sets: [WorkSet]
        var tonnageLb: Double
    }

    /// The day's PRs in display order, then folds the day into the bests. A
    /// volume PR (most tonnage in a session) shows only when nothing else did.
    mutating func detect(_ day: Day) -> [PRHit] {
        var hits: [PRHit] = []
        if let e1rm = day.e1rmLb, let best = self.e1rm, e1rm > best {
            let text = "Est. max \(HouseText.load(e1rm, whole: true)) (\(HouseText.delta(e1rm - best, whole: true)))"
            hits.append(PRHit(kind: .e1rm, value: e1rm, display: text))
        }
        if let load = day.topLoadLb, let best = self.load, load > best {
            hits.append(PRHit(kind: .load, value: load, display: "New best load: \(HouseText.load(load))"))
        }
        if let rep = repPR(day) { hits.append(rep) }
        if hits.isEmpty, let best = tonnage, day.tonnageLb > best {
            let text = "New best total: \(HouseText.load(day.tonnageLb, whole: true)) \(WeightUnit.current.symbol)"
            hits.append(PRHit(kind: .volume, value: day.tonnageLb, display: text))
        }
        fold(day)
        return hits
    }

    /// Most reps done before at this load or heavier, or nil if never that heavy.
    private func repsAtOrAbove(_ load: Double) -> Int? {
        repsAtLoad.filter { $0.key >= load }.values.max()
    }

    /// More reps than ever at that load or heavier. The heaviest such set wins.
    private func repPR(_ day: Day) -> PRHit? {
        var hit: WorkSet?
        for set in day.sets {
            guard let before = repsAtOrAbove(set.loadLb), set.reps > before else { continue }
            if hit.map({ set.loadLb > $0.loadLb }) ?? true { hit = set }
        }
        guard let hit else { return nil }
        return PRHit(
            kind: .rep, value: Double(hit.reps), display: "New best reps: \(HouseText.load(hit.loadLb)) × \(hit.reps)")
    }

    private mutating func fold(_ day: Day) {
        if let e1rm = day.e1rmLb { self.e1rm = max(self.e1rm ?? 0, e1rm) }
        if let load = day.topLoadLb { self.load = max(self.load ?? 0, load) }
        if day.tonnageLb > 0 { tonnage = max(tonnage ?? 0, day.tonnageLb) }
        for set in day.sets {
            repsAtLoad[set.loadLb] = max(repsAtLoad[set.loadLb] ?? 0, set.reps)
        }
    }
}

public enum PersonalRecords {
    /// The PRs across several exposures: the latest hit of each kind, volume
    /// only if nothing else.
    public static func across(_ days: [[PRHit]]) -> [PRHit] {
        var latest: [PRHit.Kind: PRHit] = [:]
        for hits in days {
            for hit in hits { latest[hit.kind] = hit }
        }
        if latest.count > 1 { latest[.volume] = nil }
        return PRHit.Kind.allCases.compactMap { latest[$0] }
    }
}
