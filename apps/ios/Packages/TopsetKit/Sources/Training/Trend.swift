// e1RM trend: the least-squares slope of weekly best e1RM, in lb a week.
// Worked in whole numbers so TypeScript and Swift give the same tenth.
// Ported from packages/training/src/trend.ts.

public struct WeekPoint: Codable, Hashable, Sendable {
    public var weekOf: String
    public var e1rmLb: Double

    public init(weekOf: String, e1rmLb: Double) {
        self.weekOf = weekOf
        self.e1rmLb = e1rmLb
    }
}

public struct Trend: Codable, Hashable, Sendable {
    public enum Label: String, Codable, Sendable {
        case up, flat, down
    }

    public var slopeLbPerWeek: Double
    public var label: Label
    /// Weeks from the first point to the last.
    public var weeks: Int
    public var display: String

    /// Under this many sessions there is no trend, only dots.
    public static let minExposures = 3
    /// A slope under 1 lb a week, either way, is flat.
    static let flatTenths = 10

    /// The trend of weekly best e1RM. nil with fewer than 3 exposures, or when
    /// every point is in the same week, so no slope exists.
    public static func of(_ points: [WeekPoint], exposures: Int) -> Trend? {
        guard let first = points.first, exposures >= minExposures else { return nil }
        // e1RMs are whole pounds, so the sums are exact integers.
        var count = 0
        var sx = 0
        var sy = 0
        var sxx = 0
        var sxy = 0
        var lastX = 0
        for point in points {
            let x = LocalDay.daysBetween(first.weekOf, point.weekOf) / 7
            let y = Int(point.e1rmLb)
            count += 1
            sx += x
            sy += y
            sxx += x * x
            sxy += x * y
            lastX = max(lastX, x)
        }
        let den = count * sxx - sx * sx
        guard den != 0 else { return nil }
        let slope = tenths(count * sxy - sx * sy, den)
        let label: Label = abs(slope) < flatTenths ? .flat : slope > 0 ? .up : .down
        return Trend(
            slopeLbPerWeek: Double(slope) / 10, label: label, weeks: lastX,
            display: describe(label, slope, weeks: lastX))
    }

    /// num / den in tenths, rounded half away from zero. den > 0.
    private static func tenths(_ num: Int, _ den: Int) -> Int {
        let sign = num < 0 ? -1 : 1
        return sign * ((20 * abs(num) + den) / (2 * den))
    }

    /// 6 → "0.6 lb a week": the size of a slope, without its sign.
    private static func rate(_ tenths: Int, unit: WeightUnit = .current) -> String {
        let shown = unit == .pounds ? abs(tenths) : Int(roundHalfUp(unit.fromPounds(Double(abs(tenths)))))
        return "\(shown / 10).\(shown % 10) \(unit.symbol) a week"
    }

    private static func describe(_ label: Label, _ tenths: Int, weeks: Int) -> String {
        let span = weeks == 1 ? "1 week" : "\(weeks) weeks"
        switch label {
        case .up: return "Up \(rate(tenths)) over \(span)"
        case .down: return "Down \(rate(tenths)) over \(span)"
        case .flat:
            if tenths == 0 { return "Flat for \(span)" }
            return "Flat for \(span) (\(tenths > 0 ? "+" : HouseText.minus)\(rate(tenths)))"
        }
    }
}
