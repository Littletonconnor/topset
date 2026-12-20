// How a finished run compares: against the lifter's usual (the last few runs
// of the same kind) and against their records, the way a workout's summary
// says what went up. Pure, so the summary and its tests share it.

import Foundation

/// A finished run read against the ones before it.
public struct RunReview: Sendable, Equatable {
    /// One way a run compares with the usual: positive `change` is better.
    public struct Change: Sendable, Equatable {
        public enum Kind: Sendable, Equatable { case pace, distance, heartRate }
        public var kind: Kind
        /// Seconds faster per unit for pace, metres further for distance, beats lower for heart rate.
        public var change: Double
        public var better: Bool { change > 0 }
    }

    /// A record this run set, by how it reads.
    public enum Best: Sendable, Equatable {
        /// Seconds for the fastest whole mile or km, and how much it beat the old one by.
        case fastestSplit(seconds: Double, by: Double?)
        case effort(RunEffort.Key, seconds: Double, by: Double?)
        case longest(metres: Double)
        case mostWeek(metres: Double)
    }

    /// Earlier runs the usual is taken from.
    public static let usualRuns = 4
    /// Fewer earlier runs than this and the run stands alone.
    public static let fewestToCompare = 2

    /// "Your longest since" only once the last longer run is this many days back.
    public static let longestSinceDays = 28

    /// Empty with fewer than 2 earlier runs.
    public var changes: [Change]
    /// Records this run set, the one that matters most first.
    public var bests: [Best]
    /// The last earlier run at least this long, when it was a while ago: "your longest since October".
    public var longestSince: String?

    /// `earlier` is every run of the same kind before this one, in any order;
    /// `bpm` the average heart rate of each, when known.
    public init(
        run: RunInput, bpm: Int?, earlier: [(run: RunInput, bpm: Int?)], unit: RunUnit
    ) {
        let recent = earlier.sorted { $0.run.localDate > $1.run.localDate }.prefix(Self.usualRuns)
        changes =
            recent.count < Self.fewestToCompare
            ? [] : Self.changes(run: run, bpm: bpm, usual: Array(recent), unit: unit)
        bests = earlier.isEmpty ? [] : Self.bests(run: run, earlier: earlier.map(\.run), unit: unit)
        let longer = earlier.map(\.run).filter { $0.metres >= run.metres }.max { $0.localDate < $1.localDate }
        longestSince = longer.flatMap { past in
            LocalDay.daysBetween(past.localDate, run.localDate) >= Self.longestSinceDays ? past.localDate : nil
        }
    }

    private static func changes(
        run: RunInput, bpm: Int?, usual: [(run: RunInput, bpm: Int?)], unit: RunUnit
    ) -> [Change] {
        var out: [Change] = []
        let paces = usual.compactMap { RunRecords.pace(metres: $0.run.metres, seconds: $0.run.seconds, unit: unit) }
        if let pace = RunRecords.pace(metres: run.metres, seconds: run.seconds, unit: unit), !paces.isEmpty {
            out.append(Change(kind: .pace, change: (average(paces) - pace).rounded()))
        }
        out.append(Change(kind: .distance, change: run.metres - average(usual.map(\.run.metres))))
        let beats = usual.compactMap(\.bpm).map(Double.init)
        if let bpm, !beats.isEmpty {
            out.append(Change(kind: .heartRate, change: (average(beats) - Double(bpm)).rounded()))
        }
        return out
    }

    private static func bests(run: RunInput, earlier: [RunInput], unit: RunUnit) -> [Best] {
        let before = RunRecords.of(earlier, unit: unit)
        let after = RunRecords.of(earlier + [run], unit: unit)
        var out: [Best] = []
        if let now = after.fastestSplit, now.localDate == run.localDate,
            now.value < (before.fastestSplit?.value ?? .infinity)
        {
            out.append(.fastestSplit(seconds: now.value, by: before.fastestSplit.map { $0.value - now.value }))
        }
        for key in RunEffort.Key.allCases.reversed() {
            guard let now = after.efforts.first(where: { $0.key == key }), now.localDate == run.localDate else {
                continue
            }
            let old = before.efforts.first { $0.key == key }
            if now.value < (old?.value ?? .infinity) {
                out.append(.effort(key, seconds: now.value, by: old.map { $0.value - now.value }))
            }
        }
        if let now = after.longest, now.value > (before.longest?.value ?? 0), now.localDate == run.localDate {
            out.append(.longest(metres: now.value))
        }
        if let now = after.mostWeek, now.value > (before.mostWeek?.value ?? 0),
            now.localDate == LocalDay.weekStart(run.localDate)
        {
            out.append(.mostWeek(metres: now.value))
        }
        return out
    }

    private static func average(_ values: [Double]) -> Double {
        values.isEmpty ? 0 : values.reduce(0, +) / Double(values.count)
    }
}
