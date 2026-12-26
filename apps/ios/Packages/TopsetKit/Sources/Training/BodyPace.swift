// Body pace: how fast body weight is moving against the way the lifter wants
// it to go, and how much to eat to get back. One weigh-in swings by a pound or
// two of water, so the pace is a line through up to 4 weeks of them, and it is
// only called off when it is off by more than those swings explain.
// Ported from packages/training/src/bodyPace.ts.

public enum BodyDirection: String, Codable, Hashable, Sendable, CaseIterable {
    case gain, hold, lose
}

/// The pace to aim for and the paces that are fine, in pounds a week. Losing
/// is below zero.
public struct BodyTarget: Codable, Hashable, Sendable {
    public var aim: Double
    public var low: Double
    public var high: Double

    enum CodingKeys: String, CodingKey {
        case aim = "aim_lb_week"
        case low = "low_lb_week"
        case high = "high_lb_week"
    }

    /// Shares of body weight a week. Faster gain is mostly fat, and faster
    /// loss costs muscle. An advanced lifter builds muscle more slowly, so
    /// more of a fast gain is fat.
    public init(_ direction: BodyDirection, weightLb: Double, advanced: Bool) {
        let shares: (aim: Double, low: Double, high: Double) =
            switch direction {
            case .gain: (0.0025, 0.001, advanced ? 0.0035 : 0.005)
            case .hold: (0, -0.002, 0.002)
            case .lose: (-0.006, -0.01, -0.003)
            }
        aim = shares.aim * weightLb
        low = shares.low * weightLb
        high = shares.high * weightLb
    }
}

public struct BodyPace: Codable, Hashable, Sendable {
    public enum Verdict: String, Codable, Hashable, Sendable {
        case on, above, below
    }

    /// Pounds a week, to a tenth.
    public var lbWeek: Double
    public var verdict: Verdict
    /// What to add to a day's eating, or take off it when below zero, to get
    /// back to the aim. Zero when on pace.
    public var caloriesDay: Double

    enum CodingKeys: String, CodingKey {
        case lbWeek = "lb_week"
        case verdict
        case caloriesDay = "calories_day"
    }

    /// How far back the line looks.
    public static let paceDays = 28
    /// Food and water move the first week more than fat or muscle do.
    public static let settleDays = 7
    /// Days the weigh-ins must span, and how many there must be.
    public static let minSpanDays = 14
    public static let minWeighIns = 5
    /// A pound a week is about 500 calories a day.
    private static let caloriesPerLbWeek = 500.0

    /// The pace since the lifter chose a direction on `since`. Nil until there
    /// are enough weigh-ins after the first week to tell. At most one entry a
    /// day, in any order.
    public static func of(_ entries: [BodyEntry], since: String, target: BodyTarget) -> BodyPace? {
        let last = entries.map(\.localDate).max() ?? since
        let from = max(LocalDay.adding(settleDays, to: since), LocalDay.adding(-(paceDays - 1), to: last))
        let read = entries.filter { $0.localDate >= from }.sorted { $0.localDate < $1.localDate }
        guard let first = read.first, read.count >= minWeighIns,
            LocalDay.daysBetween(first.localDate, last) >= minSpanDays
        else { return nil }
        let line = Line(read, from: first.localDate)
        let verdict = line.verdict(target)
        let size = (abs(line.perWeek) * 10).rounded(.toNearestOrAwayFromZero) / 10
        return BodyPace(
            lbWeek: line.perWeek < 0 && size > 0 ? -size : size, verdict: verdict,
            caloriesDay: verdict == .on ? 0 : caloriesBack(target, line.perWeek))
    }

    /// To the nearest 50, from 100 to 500. A lifter already eating less to
    /// lose weight is never told to take off more than 300.
    private static func caloriesBack(_ target: BodyTarget, _ perWeek: Double) -> Double {
        let offLb = target.aim - perWeek
        let most = target.aim < 0 && offLb < 0 ? 300.0 : 500
        return (offLb < 0 ? -1 : 1) * calories(offLb: abs(offLb), most: most)
    }

    /// A day's eating that moves the pace by `offLb` a week: to the nearest 50, from 100 to `most`.
    public static func calories(offLb: Double, most: Double = 500) -> Double {
        let size = (offLb * caloriesPerLbWeek / 50).rounded(.toNearestOrAwayFromZero) * 50
        return min(most, max(100, size))
    }
}

/// A least-squares line through weigh-ins.
private struct Line {
    let perWeek: Double
    /// How far the pace could be out from day-to-day swings alone: one
    /// standard error.
    let doubt: Double

    init(_ entries: [BodyEntry], from first: String) {
        let count = Double(entries.count)
        let weeks = entries.map { Double(LocalDay.daysBetween(first, $0.localDate)) / 7 }
        let meanWeek = weeks.reduce(0, +) / count
        let meanValue = entries.map(\.value).reduce(0, +) / count
        let points = zip(weeks, entries).map { (week: $0 - meanWeek, value: $1.value - meanValue) }
        let spread = points.map { $0.week * $0.week }.reduce(0, +)
        let slope = points.map { $0.week * $0.value }.reduce(0, +) / spread
        let missed = points.map { ($0.value - slope * $0.week) * ($0.value - slope * $0.week) }.reduce(0, +)
        perWeek = slope
        doubt = (missed / (count - 2) / spread).squareRoot()
    }

    func verdict(_ target: BodyTarget) -> BodyPace.Verdict {
        if perWeek - doubt > target.high { return .above }
        return perWeek + doubt < target.low ? .below : .on
    }
}
