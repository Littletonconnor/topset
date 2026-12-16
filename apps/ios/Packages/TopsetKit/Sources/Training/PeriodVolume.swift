// Hard sets a week for a period, per muscle group or muscle, beside the prior
// period and a typical target band. Ported from packages/training/src/periodVolume.ts.

public enum VolumeBy: String, Codable, Sendable {
    case group, muscle
}

/// Same words as validate_program: "Hamstrings 6, at the bottom of 6–12" is low_edge.
public enum BandStatus: String, Codable, Sendable {
    case low
    case lowEdge = "low_edge"
    case ok
    case highEdge = "high_edge"
    case high

    /// Within this many sets of either end of a band is "on the edge". A
    /// band that starts at 0 has no low edge: no sets is fine there.
    static let edgeSets = 1.0

    public init(hardSets: Double, range: Bounds) {
        if hardSets < range.min {
            self = .low
        } else if hardSets > range.max {
            self = .high
        } else if range.min > 0, hardSets < range.min + Self.edgeSets {
            self = .lowEdge
        } else if hardSets > range.max - Self.edgeSets {
            self = .highEdge
        } else {
            self = .ok
        }
    }
}

public struct VolumeRow: Codable, Hashable, Sendable {
    public var key: String
    /// Hard sets a week, to the half set.
    public var hardSets: Double
    /// The same for the compare period; nil with no comparison.
    public var prior: Double?
    /// "10–14", or nil for muscles.
    public var target: String?
    public var status: BandStatus?
}

public struct PeriodVolume: Hashable, Sendable {
    /// The weekly hard sets that build muscle, per group, with a helper set
    /// counted half. Big muscles 10–20; arms is biceps 8–18 plus triceps
    /// 8–18; shoulders is side delts 8–20, rear delts 8–20 and front delts
    /// 0–12; calves 8–16; glutes and core need no direct work. The evidence is
    /// beside `GROUP_TARGETS` in periodVolume.ts. Not the lifter's own: the
    /// summary's caveats say so.
    public static let groupTargets: [MuscleGroup: Bounds] = [
        .chest: Bounds(min: 10, max: 20),
        .back: Bounds(min: 10, max: 20),
        .shoulders: Bounds(min: 16, max: 52),
        .quads: Bounds(min: 10, max: 20),
        .hamstrings: Bounds(min: 10, max: 20),
        .glutes: Bounds(min: 0, max: 20),
        .arms: Bounds(min: 16, max: 36),
        .calves: Bounds(min: 8, max: 16),
        .core: Bounds(min: 0, max: 20),
    ]

    public var rows: [VolumeRow]
    public var tonnageLb: Double
    public var unknownExercises: [String]

    /// Rows for every group or muscle trained in either period, in catalog order.
    /// Longer periods report the weekly average, against the same weekly bands.
    public init(
        sessions: [SessionInput],
        catalog: ExerciseCatalog,
        period: (from: String, to: String),
        compare: (from: String, to: String)?,
        by: VolumeBy
    ) {
        let now = Totals(sessions, catalog, period, by)
        let before = compare.map { Totals(sessions, catalog, $0, by) }
        let keys = by == .group ? MuscleGroup.allCases.map(\.rawValue) : Muscle.allCases.map(\.rawValue)
        rows = keys.compactMap { key in
            let current = now.sets[key] ?? 0
            let prior = before?.sets[key] ?? 0
            guard current != 0 || prior != 0 else { return nil }
            let hardSets = Self.toHalf(current / Self.weeks(in: period))
            let priorSets = compare.map { Self.toHalf(prior / Self.weeks(in: $0)) }
            guard by == .group, let group = MuscleGroup(rawValue: key), let range = Self.groupTargets[group] else {
                return VolumeRow(key: key, hardSets: hardSets, prior: priorSets, target: nil, status: nil)
            }
            return VolumeRow(
                key: key, hardSets: hardSets, prior: priorSets, target: Self.text(range),
                status: BandStatus(hardSets: hardSets, range: range))
        }
        tonnageLb = now.tonnage
        unknownExercises = now.unknown
    }

    /// { min: 10, max: 14 } → "10–14".
    public static func text(_ range: Bounds) -> String {
        "\(HouseText.sets(range.min))\u{2013}\(HouseText.sets(range.max))"
    }

    /// Weeks in a window, never under one, so a short window isn't scaled up.
    private static func weeks(in window: (from: String, to: String)) -> Double {
        max(1, Double(LocalDay.daysBetween(window.from, window.to) + 1) / 7)
    }

    private static func toHalf(_ value: Double) -> Double { roundHalfUp(value * 2) / 2 }

    private struct Totals {
        var sets: [String: Double] = [:]
        var tonnage = 0.0
        var unknown: [String] = []

        init(
            _ sessions: [SessionInput], _ catalog: ExerciseCatalog, _ window: (from: String, to: String), _ by: VolumeBy
        ) {
            let inWindow = sessions.filter { $0.localDate >= window.from && $0.localDate <= window.to }
            for week in Volume.weekly(inWindow, catalog: catalog) {
                for (key, count) in by == .group ? week.byGroup : week.byMuscle {
                    sets[key, default: 0] += count
                }
                tonnage += week.tonnageLb
                for id in week.unknownExercises where !unknown.contains(id) { unknown.append(id) }
            }
        }
    }
}
