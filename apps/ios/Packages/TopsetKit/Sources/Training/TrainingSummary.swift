// Everything get_training_summary and save_report need for a period, in one
// pass over the history. Ported from packages/training/src/summary.ts.

public struct TrainingSummary: Codable, Hashable, Sendable {
    public struct LiftPR: Codable, Hashable, Sendable {
        public var kind: PRHit.Kind
        public var value: Double
        public var display: String
        public var exerciseId: String
    }

    public struct Input: Sendable {
        /// The lifter's local date now.
        public var today: String
        public var period: Span
        public var compare: CompareSpan?
        /// Every session up to today: PRs are judged against all of them.
        public var sessions: [SessionInput]
        public var catalog: ExerciseCatalog
        public var planned: [PlannedSessionInput]
        /// The block the period belongs to; adds weeks and lifts' block change with series.
        public var block: BlockInput?
        /// nil without health access.
        public var metrics: [MetricInput]?
        public var volumeBy: VolumeBy
        public var series: Bool

        public init(
            today: String, period: Span, compare: CompareSpan?, sessions: [SessionInput], catalog: ExerciseCatalog,
            planned: [PlannedSessionInput], block: BlockInput?, metrics: [MetricInput]?, volumeBy: VolumeBy,
            series: Bool
        ) {
            self.today = today
            self.period = period
            self.compare = compare
            self.sessions = sessions
            self.catalog = catalog
            self.planned = planned
            self.block = block
            self.metrics = metrics
            self.volumeBy = volumeBy
            self.series = series
        }

        /// The period is the whole block (a block review), not one of its weeks.
        var blockPeriod: BlockInput? {
            guard let block, period.from == block.start, period.to == block.end else { return nil }
            return block
        }

        /// A block's series starts at its first week; other periods show the last 6 weeks.
        var seriesFrom: String? {
            guard series else { return nil }
            if blockPeriod != nil { return period.from }
            return LocalDay.adding(-7 * (LiftFigures.sparklineWeeks - 1), to: LocalDay.weekStart(period.to))
        }
    }

    public var period: Span
    public var compare: CompareSpan?
    public var adherence: Adherence
    public var sessions: Int
    public var tonnageLb: Double
    /// Lifts trained in the period, most notable first: PRs, then flags, then hard sets.
    public var lifts: [LiftFigures]
    public var volume: [VolumeRow]
    public var prs: [LiftPR]
    public var recovery: Recovery?
    /// Block periods with series only.
    public var weeks: [BlockWeek]?
    public var caveats: [String]

    public init(_ input: Input) {
        let period = input.period
        let asOf = period.to < input.today ? period.to : input.today
        let history = LiftHistory(input.sessions, catalog: input.catalog)
        let window = (from: period.from, to: period.to)
        let lifts = history.lifts.compactMap {
            LiftFigures(
                history: $0, period: window, compare: input.compare, asOf: asOf, today: input.today,
                seriesFrom: input.seriesFrom, block: input.blockPeriod)
        }
        .sorted(by: Self.moreNotable)
        let volume = PeriodVolume(
            sessions: input.sessions, catalog: input.catalog, period: window,
            compare: input.compare.map { (from: $0.from, to: $0.to) }, by: input.volumeBy)
        let recovery = input.metrics.flatMap { Recovery.over($0, from: period.from, to: period.to, asOf: asOf) }
        self.period = period
        compare = input.compare
        adherence = Adherence(
            planned: input.planned, sessions: input.sessions, from: period.from, to: period.to, asOf: input.today,
            weekFrom: input.block?.start)
        sessions =
            input.sessions.filter {
                ($0.status ?? .completed) == .completed && $0.localDate >= period.from && $0.localDate <= period.to
            }
            .count
        tonnageLb = volume.tonnageLb
        self.volume = volume.rows
        prs = lifts.flatMap { lift in
            lift.prs.map { LiftPR(kind: $0.kind, value: $0.value, display: $0.display, exerciseId: lift.exerciseId) }
        }
        self.lifts = lifts
        self.recovery = recovery
        caveats = SummaryCaveats.make(input: input, history: history, volume: volume, recovery: recovery)
        if input.series, let block = input.blockPeriod {
            weeks = BlockWeek.rows(block: block, planned: input.planned, sessions: input.sessions, asOf: input.today)
        }
    }

    private static func notability(_ lift: LiftFigures) -> Int {
        (lift.prs.isEmpty ? 0 : 2) + (lift.flags.stall || lift.flags.rpeDrift ? 1 : 0)
    }

    private static func moreNotable(_ lhs: LiftFigures, _ rhs: LiftFigures) -> Bool {
        if notability(lhs) != notability(rhs) { return notability(lhs) > notability(rhs) }
        if lhs.hardSets != rhs.hardSets { return lhs.hardSets > rhs.hardSets }
        return lhs.exerciseId < rhs.exerciseId
    }
}
