// One lift's figures for a period: its top set, e1RM against the comparison,
// PRs and flags, and with series the weekly e1RM a sparkline draws.
// Ported from packages/training/src/liftSummary.ts.

public struct LiftFigures: Codable, Hashable, Sendable {
    public struct TopSetLine: Codable, Hashable, Sendable {
        public var loadLb: Double
        public var reps: Int
        public var rpe: Double?
        public var display: String
        public var date: String
        public var daysAgo: Int
    }

    public struct E1RMChange: Codable, Hashable, Sendable {
        public var valueLb: Double
        public var changeLb: Double?
        public var vs: CompareSpan.Versus?
        /// "Est. max 382 (+6)", "Est. max 88 (=)", or "Est. max 382" with nothing to compare.
        public var display: String
    }

    public struct E1RMWeek: Codable, Hashable, Sendable {
        public var weekOf: String
        public var e1rmLb: Double
        /// "185 × 8 @ 8".
        public var bestSet: String
    }

    public struct BlockChange: Codable, Hashable, Sendable {
        public var startLb: Double
        public var endLb: Double
        public var changeLb: Double
        /// The block week the lift first appears, so a lift added later says "from week 4".
        public var fromWeek: Int
        public var display: String
    }

    public struct Flags: Codable, Hashable, Sendable {
        public var pr: [PRHit.Kind]
        public var stall: Bool
        public var rpeDrift: Bool
    }

    /// A report's sparkline shows this many weeks, the reported week last.
    public static let sparklineWeeks = 6

    public var exerciseId: String
    public var topSet: TopSetLine
    public var e1rm: E1RMChange?
    public var flags: Flags
    public var prs: [PRHit]
    /// Hard sets in the period, which ranks lifts.
    public var hardSets: Double
    /// Series only: weeks with an e1RM, oldest first.
    public var e1rmByWeek: [E1RMWeek]?
    /// Series only: sessions in the series window.
    public var exposures: Int?
    /// Block periods only.
    public var block: BlockChange?

    /// nil when the lift has no load-based work set in the period (timed holds, cardio).
    /// Flags and days ago are judged on `asOf`; `seriesFrom` adds the weekly e1RM.
    public init?(
        history: [LiftExposure],
        period: (from: String, to: String),
        compare: CompareSpan?,
        asOf: String,
        today: String,
        seriesFrom: String?,
        block: BlockInput?
    ) {
        let inPeriod = history.within(period.from, period.to)
        guard let id = history.first?.exerciseId, let top = Self.topSet(inPeriod, today: today) else { return nil }
        let prior = compare.flatMap { Self.bestE1RM(history.within($0.from, $0.to)) }
        let prs = PersonalRecords.across(inPeriod.map(\.prs))
        let flags = LiftFlags(history, asOf: asOf)
        exerciseId = id
        topSet = top
        e1rm = Self.change(Self.bestE1RM(inPeriod), prior: prior, compare: compare)
        self.flags = Flags(pr: prs.map(\.kind), stall: flags.stall, rpeDrift: flags.rpeDrift)
        self.prs = prs
        hardSets = inPeriod.reduce(0) { $0 + $1.hardSets }
        guard let seriesFrom else { return }
        let series = history.within(seriesFrom, period.to)
        let weeks = Self.byWeek(series)
        e1rmByWeek = weeks
        exposures = series.count
        self.block = block.flatMap { Self.blockChange(weeks, $0) }
    }

    private static func bestE1RM(_ exposures: [LiftExposure]) -> Double? {
        exposures.compactMap(\.e1rmLb).max()
    }

    private static func topSet(_ exposures: [LiftExposure], today: String) -> TopSetLine? {
        var top: (set: WorkSet, date: String)?
        for exposure in exposures {
            guard let set = exposure.topSet else { continue }
            if set.isHeavier(than: top?.set) { top = (set, exposure.localDate) }
        }
        guard let top else { return nil }
        return TopSetLine(
            loadLb: top.set.loadLb, reps: top.set.reps, rpe: top.set.rpe, display: top.set.display,
            date: top.date, daysAgo: max(0, LocalDay.daysBetween(top.date, today)))
    }

    private static func change(_ value: Double?, prior: Double?, compare: CompareSpan?) -> E1RMChange? {
        guard let value else { return nil }
        guard let compare, let prior else {
            return E1RMChange(
                valueLb: value, changeLb: nil, vs: compare?.vs,
                display: "Est. max \(HouseText.load(value, whole: true))")
        }
        let change = value - prior
        return E1RMChange(
            valueLb: value, changeLb: change, vs: compare.vs,
            display: "Est. max \(HouseText.load(value, whole: true)) (\(HouseText.delta(change, whole: true)))")
    }

    /// Best e1RM per calendar week, oldest first; weeks without one are left out.
    static func byWeek(_ exposures: [LiftExposure]) -> [E1RMWeek] {
        var weeks: [E1RMWeek] = []
        for exposure in exposures {
            guard let e1rm = exposure.e1rmLb, let set = exposure.e1rmSet else { continue }
            let week = E1RMWeek(weekOf: exposure.weekOf, e1rmLb: e1rm, bestSet: set.display)
            if let index = weeks.firstIndex(where: { $0.weekOf == exposure.weekOf }) {
                if e1rm > weeks[index].e1rmLb { weeks[index] = week }
            } else {
                weeks.append(week)
            }
        }
        return weeks
    }

    /// From the first block week the lift has an e1RM to the last. Deload
    /// weeks are left out, so a block ending on a deload isn't read as a loss.
    static func blockChange(_ weeks: [E1RMWeek], _ block: BlockInput) -> BlockChange? {
        let weekNumber = { (week: E1RMWeek) in block.week(of: block.calendarWeekInBlock(week.weekOf)) }
        let isDeload = { (week: E1RMWeek) in block.deloadWeeks.contains(weekNumber(week) ?? 0) }
        let working = weeks.contains { !isDeload($0) } ? weeks.filter { !isDeload($0) } : weeks
        guard let first = working.first, let last = working.last, let fromWeek = weekNumber(first) else {
            return nil
        }
        let change = last.e1rmLb - first.e1rmLb
        let display =
            "Est. max \(HouseText.load(first.e1rmLb, whole: true)) \u{2192} \(HouseText.load(last.e1rmLb, whole: true)) (\(HouseText.delta(change, whole: true)))"
        return BlockChange(
            startLb: first.e1rmLb, endLb: last.e1rmLb, changeLb: change, fromWeek: fromWeek, display: display)
    }
}
