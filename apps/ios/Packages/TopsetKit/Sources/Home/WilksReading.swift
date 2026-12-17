import Foundation
import Store
import Training

/// Wilks for Home: the score from the latest estimated max on squat, bench
/// press and deadlift and the 7-day average body weight, what each lift adds,
/// and the score at each session of the three, worked out from Home's data on
/// the lifter's scale. Variations (front or low-bar squat, sumo, incline) never count.
nonisolated struct WilksReading: Equatable, Sendable {
    /// One lift's share of the score.
    struct Part: Equatable, Identifiable, Sendable {
        let id: String
        let name: String
        let e1rmLb: Double
        let points: Double
        let asOf: Date
    }

    struct Point: Equatable, Sendable {
        let date: Date
        let score: Double
    }

    /// What stands between the lifter and a score, the first that applies.
    enum Missing: Error, Equatable, Sendable {
        /// The lifts with no estimated max yet, by name.
        case lifts([String])
        case bodyweight
        case scale
    }

    let score: Double
    let scale: Wilks.Scale
    /// Squat, bench press, deadlift.
    let parts: [Part]
    let totalLb: Double
    let bodyweightLb: Double
    /// Against the score 4 weeks ago; nil without one then.
    let change4w: Double?
    /// Oldest first, at each session of the three lifts once all three have a max.
    let series: [Point]

    /// Short names, as a meet calls them.
    static func name(_ exerciseID: String) -> String {
        switch exerciseID {
        case "back-squat": String(localized: "Squat")
        case "barbell-bench-press": String(localized: "Bench press")
        default: String(localized: "Deadlift")
        }
    }

    /// The reading Home worked out for this scale, or what it still needs.
    static func reading(_ data: HomeData, scale: Wilks.Scale?) -> Result<WilksReading, Missing> {
        if let missing = data.wilksMissing { return .failure(missing) }
        guard let scale, let reading = data.wilks[scale] else { return .failure(.scale) }
        return .success(reading)
    }

    /// Works the reading out; Home's data build calls it once per scale, off the main actor.
    static func read(_ data: HomeData, scale: Wilks.Scale?) -> Result<WilksReading, Missing> {
        let lifts = Wilks.lifts.compactMap { data.lifts[$0] }
        if lifts.count < Wilks.lifts.count {
            return .failure(.lifts(Wilks.lifts.filter { data.lifts[$0] == nil }.map(name)))
        }
        guard let bodyweight = BodyTrend.of(data.bodyweights)?.average7d else { return .failure(.bodyweight) }
        guard let scale else { return .failure(.scale) }
        let total = lifts.reduce(0) { $0 + $1.e1rmLb }
        let parts = lifts.map { lift in
            Part(
                id: lift.exerciseID, name: name(lift.exerciseID), e1rmLb: lift.e1rmLb,
                points: Wilks.points(lift.e1rmLb, bodyweightLb: bodyweight, scale: scale), asOf: lift.asOf)
        }
        let score = Wilks.points(total, bodyweightLb: bodyweight, scale: scale)
        let series = Self.series(lifts, bodyweights: data.bodyweights, scale: scale, fallback: bodyweight)
        let monthAgo = data.now.addingTimeInterval(-28 * 86_400)
        let then = series.last { $0.date <= monthAgo }
        return .success(
            WilksReading(
                score: score, scale: scale, parts: parts, totalLb: total, bodyweightLb: bodyweight,
                change4w: then.map { score - $0.score }, series: series))
    }

    /// The score after each session of the three lifts, from each lift's max
    /// then and the 7-day average body weight then (or the first one known).
    /// One pass over dates, lifts and weigh-ins, each walked in order.
    static func series(_ lifts: [HomeData.Lift], bodyweights: [BodyEntry], scale: Wilks.Scale, fallback: Double)
        -> [Point]
    {
        let dates = Set(lifts.flatMap(\.dates)).sorted()
        let sorted = bodyweights.sorted { $0.localDate < $1.localDate }
        // Each lift's latest session on or before the date, and the weigh-ins known by then.
        var latest = lifts.map { _ in -1 }
        var known = 0
        var averages: [Int: Double] = [:]
        return dates.compactMap { date in
            for (index, lift) in lifts.enumerated() {
                while latest[index] + 1 < lift.dates.count, lift.dates[latest[index] + 1] <= date { latest[index] += 1 }
            }
            let day = LocalDate.string(for: date)
            while known < sorted.count, sorted[known].localDate <= day { known += 1 }
            guard latest.allSatisfy({ $0 >= 0 }) else { return nil }
            let total = zip(lifts, latest).reduce(0.0) { $0 + $1.0.points[$1.1] }
            let bodyweight: Double
            if known == 0 {
                bodyweight = sorted.first?.value ?? fallback
            } else if let average = averages[known] {
                bodyweight = average
            } else {
                bodyweight = BodyTrend.average7d(sorted: sorted[..<known]) ?? fallback
                averages[known] = bodyweight
            }
            return Point(date: date, score: Wilks.points(total, bodyweightLb: bodyweight, scale: scale))
        }
    }
}

nonisolated extension HomeData {
    /// Wilks on both scales, once per build, so the card only reads it.
    mutating func workOutWilks() {
        for scale in Wilks.Scale.allCases {
            switch WilksReading.read(self, scale: scale) {
            case .success(let reading): wilks[scale] = reading
            case .failure(let missing): wilksMissing = missing
            }
        }
    }
}
