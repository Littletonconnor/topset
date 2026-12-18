// Where a Wilks score stands among raw powerlifters of the same sex and age
// group. The table is each lifter's best raw full-power (squat, bench press,
// deadlift) meet total since 2015 from OpenPowerlifting's public-domain data
// (12 Dec 2026), scored with the original Wilks formula. Age groups follow the
// meet age classes, by the age reached this calendar year.
// Ported from packages/training/src/wilksStanding.ts.

import Foundation

public enum WilksStanding {
    /// The meet age classes, youngest first.
    public enum AgeGroup: String, Codable, CaseIterable, Sendable {
        case ages14to18 = "14-18"
        case ages19to23 = "19-23"
        case ages24to39 = "24-39"
        case ages40to49 = "40-49"
        case ages50to59 = "50-59"
        case ages60to69 = "60-69"
        case ages70up = "70+"

        /// The youngest age in the group.
        public var start: Int {
            switch self {
            case .ages14to18: 14
            case .ages19to23: 19
            case .ages24to39: 24
            case .ages40to49: 40
            case .ages50to59: 50
            case .ages60to69: 60
            case .ages70up: 70
            }
        }

        /// The oldest age in the group; nil for the last.
        public var end: Int? {
            switch self {
            case .ages70up: nil
            default: AgeGroup.allCases.first { $0.start > start }.map { $0.start - 1 }
            }
        }

        /// The group for an age this year, or nil under 14.
        public init?(age: Int) {
            guard let group = AgeGroup.allCases.last(where: { age >= $0.start }) else { return nil }
            self = group
        }
    }

    /// Where one score stands.
    public struct Reading: Equatable, Sendable {
        /// Whole percent of the field this score beats, 0 to 99.
        public let percent: Int
        /// The age group compared with; nil compares with every age.
        public let group: AgeGroup?
        /// The middle lifter's score in that field.
        public let median: Double
        /// The score that starts the top 10%.
        public let top10: Double
        public let lifters: Int
    }

    /// The percentiles each row of the table gives the score at.
    public static let percentiles: [Double] = [
        1, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 90, 95, 99,
    ]

    /// Where a score stands among lifters on this scale, in the age group when the age is known.
    public static func reading(_ score: Double, scale: Wilks.Scale, age: Int?) -> Reading {
        let group = age.flatMap(AgeGroup.init(age:))
        let table = scale == .men ? men : women
        let field = group.flatMap { table.groups[$0] } ?? table.all
        return Reading(
            percent: percentBelow(score, field.scores), group: group,
            median: field.scores[percentiles.firstIndex(of: 50) ?? 0],
            top10: field.scores[percentiles.firstIndex(of: 90) ?? 0], lifters: field.lifters)
    }

    /// The share of the field below a score, read along the table between its percentiles.
    static func percentBelow(_ score: Double, _ scores: [Double]) -> Int {
        guard let above = scores.firstIndex(where: { $0 > score }) else { return 99 }
        guard above > 0 else { return 0 }
        let low = scores[above - 1]
        let high = scores[above]
        let from = percentiles[above - 1]
        let to = percentiles[above]
        return Int((from + (to - from) * (score - low) / (high - low)).rounded(.down))
    }
}
