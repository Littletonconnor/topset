// A block that ramps, ported from packages/training/src/blockRamp.ts: effort
// climbs about a point over each run of training weeks between deloads, and
// a muscle gains a set a week while every exercise for it meets its target,
// up to a weekly cap. Shared fixture: block-ramp.json.

public enum BlockRamp {
    public struct Lift: Codable, Hashable, Sendable {
        public var mechanic: Mechanic
        public var loadingType: LoadingType

        public init(mechanic: Mechanic, loadingType: LoadingType) {
            self.mechanic = mechanic
            self.loadingType = loadingType
        }
    }

    public struct Week: Codable, Hashable, Sendable {
        /// 1-based block week.
        public var week: Int
        public var weeks: Int
        public var deloads: [Int]

        public init(week: Int, weeks: Int, deloads: [Int]) {
            self.week = week
            self.weeks = weeks
            self.deloads = deloads
        }
    }

    public struct Slot: Codable, Hashable, Sendable {
        public var slotKey: String
        public var sets: Int
        public var primary: [String]
        public var secondary: [String]
        /// A lift written as a percent keeps its sets: its weight is what climbs.
        public var fixed: Bool

        public init(slotKey: String, sets: Int, primary: [String], secondary: [String], fixed: Bool = false) {
            self.fixed = fixed
            self.slotKey = slotKey
            self.sets = sets
            self.primary = primary
            self.secondary = secondary
        }

        public init(from decoder: any Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            self.init(
                slotKey: try values.decode(String.self, forKey: .slotKey),
                sets: try values.decode(Int.self, forKey: .sets),
                primary: try values.decode([String].self, forKey: .primary),
                secondary: try values.decode([String].self, forKey: .secondary),
                fixed: try values.decodeIfPresent(Bool.self, forKey: .fixed) ?? false)
        }
    }

    /// A slot holds at most this many sets, as the program schema allows.
    static let slotMax = 10
    static let secondaryCredit = 0.5

    /// How far a slot's RPE climbs over a run: 1 for barbell compounds and isolation, 2 for other compounds.
    public static func points(_ lift: Lift) -> Int {
        lift.mechanic == .isolation || lift.loadingType == .barbell ? 1 : 2
    }

    /// The highest RPE a ramp reaches: 10 only on isolation and machine work.
    public static func cap(_ lift: Lift) -> Double {
        lift.mechanic == .isolation || lift.loadingType == .machine ? 10 : 9
    }

    /// Where the week sits in its run of training weeks between deloads; nil on a deload week.
    public static func run(of at: Week) -> (index: Int, length: Int)? {
        let deload = Set(at.deloads)
        guard !deload.contains(at.week), at.week >= 1, at.week <= at.weeks else { return nil }
        var start = at.week
        while start > 1, !deload.contains(start - 1) { start -= 1 }
        var end = at.week
        while end < at.weeks, !deload.contains(end + 1) { end += 1 }
        return (at.week - start, end - start + 1)
    }

    /// The slot's RPE range for this week: shifted up with the run, capped, never below where it started.
    public static func rpe(_ rpe: Bounds, lift: Lift, at: Week) -> Bounds {
        guard let run = run(of: at), run.length >= 2 else { return rpe }
        let shift = (Double(points(lift) * run.index) / Double(run.length - 1)).rounded()
        let top = Swift.min(Swift.max(cap(lift), rpe.max), rpe.max + shift)
        return Bounds(min: Swift.min(top, rpe.min + shift), max: top)
    }

    /// A week met its target: every working set reached the bottom of the reps, no harder than the top RPE.
    public static func met(reps: Bounds?, rpe: Bounds?, sets: [SetInput]) -> Bool {
        let work = sets.filter { $0.type != .warmup }
        guard !work.isEmpty else { return false }
        return work.allSatisfy { set in
            let enough = reps.map { Double(set.reps ?? 0) >= $0.min } ?? true
            let easy = rpe.flatMap { top in set.rpe.map { $0 <= top.max } } ?? true
            return enough && easy
        }
    }

    /// Sets to add to each slot this week. For each earlier week of the run
    /// (oldest first, the slots that met their target), a muscle gains at most
    /// one set, and only while no muscle passes the weekly cap.
    public static func sets(slots: [Slot], met: [[String]], cap: Double) -> [String: Int] {
        var extra: [String: Int] = [:]
        for week in met {
            var grown = Set<String>()
            for muscle in musclesMet(slots, met: week) where !grown.contains(muscle) {
                guard let slot = slot(for: muscle, slots: slots, extra: extra, cap: cap) else { continue }
                extra[slot.slotKey, default: 0] += 1
                grown.formUnion(slot.primary)
            }
        }
        return extra
    }

    static func weekly(_ slots: [Slot], extra: [String: Int]) -> [String: Double] {
        var total: [String: Double] = [:]
        for slot in slots {
            let sets = Double(slot.sets + extra[slot.slotKey, default: 0])
            for muscle in slot.primary { total[muscle, default: 0] += sets }
            for muscle in slot.secondary { total[muscle, default: 0] += sets * secondaryCredit }
        }
        return total
    }

    static func slot(for muscle: String, slots: [Slot], extra: [String: Int], cap: Double) -> Slot? {
        let totals = weekly(slots, extra: extra)
        let open = slots.filter { slot in
            slot.primary.contains(muscle) && !slot.fixed && slot.sets + extra[slot.slotKey, default: 0] < slotMax
                && slot.primary.allSatisfy { totals[$0, default: 0] + 1 <= cap }
                && slot.secondary.allSatisfy { totals[$0, default: 0] + secondaryCredit <= cap }
        }
        var best: Slot?
        for slot in open where best.map({ extra[slot.slotKey, default: 0] < extra[$0.slotKey, default: 0] }) ?? true {
            best = slot
        }
        return best
    }

    static func musclesMet(_ slots: [Slot], met: [String]) -> [String] {
        let done = Set(met)
        var seen = Set<String>()
        let muscles = slots.flatMap(\.primary).filter { seen.insert($0).inserted }
        return muscles.filter { muscle in
            slots.filter { $0.primary.contains(muscle) }.allSatisfy { done.contains($0.slotKey) }
        }
    }
}
