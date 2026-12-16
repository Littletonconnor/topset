import Foundation

/// One number Topset resolved for an insight and froze: `InsightFigure` in
/// packages/schema/src/insightParts.ts. The phone draws it as it came.
public struct InsightFigureRecord: Codable, Hashable, Sendable {
    /// A dated value, oldest first, for a line or bars.
    public struct Point: Codable, Hashable, Sendable {
        /// "2026-12-14".
        public var date: String
        public var value: Double
    }

    /// The period it covers, "This block".
    public struct Period: Codable, Hashable, Sendable {
        public var label: String
        public var from: String
        public var to: String
    }

    /// "e1rm", "hard_sets", "sessions", "records", "sleep" or "hrv".
    public var metric: String
    /// "Est. max · Squat".
    public var label: String
    public var period: Period
    public var value: Double?
    /// "282 lb".
    public var display: String
    /// "Top set 245 × 6 @ 8".
    public var detail: String?
    /// "+18 lb"; nil without a comparison.
    public var changeDisplay: String?
    public var series: [Point]

    public init(
        metric: String, label: String, display: String, changeDisplay: String? = nil, series: [Point] = []
    ) {
        self.metric = metric
        self.label = label
        period = Period(label: "", from: "", to: "")
        value = nil
        self.display = display
        detail = nil
        self.changeDisplay = changeDisplay
        self.series = series
    }

    enum CodingKeys: String, CodingKey {
        case metric
        case label
        case period
        case value
        case display
        case detail
        case changeDisplay = "change_display"
        case series
    }
}

/// An insight's one action row: Topset's label and what the tap opens.
public struct InsightActionRecord: Codable, Hashable, Sendable {
    /// "review_proposal", "open_exercise", "track_goal", "read_report", "open_history" or "ask_ai".
    public var kind: String
    /// "Review change", "Open Squat", "Ask Claude why".
    public var label: String
    /// "Waiting for you", beside a pending proposal.
    public var aside: String?
    public var proposalID: String?
    public var exerciseID: String?
    public var reportID: String?
    public var goal: LifterGoalRecord.Target?

    public init(kind: String, label: String) {
        self.kind = kind
        self.label = label
    }

    enum CodingKeys: String, CodingKey {
        case kind
        case label
        case aside
        case proposalID = "proposal_id"
        case exerciseID = "exercise_id"
        case reportID = "report_id"
        case goal
    }
}
