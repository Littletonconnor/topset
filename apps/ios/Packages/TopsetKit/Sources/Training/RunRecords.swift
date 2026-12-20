// A runner's records, from their runs: the fastest mile (or km, for a lifter on
// kilograms), the fastest 5K, 10K and half marathon, the longest run and the
// most distance in one calendar week. Splits come from the run's own per-mile
// or per-km data when it has them; a typed run gives its average pace instead.
// Ported from packages/training/src/runRecords.ts; both run run-records.json.

/// One split of a run: usually a whole mile or km, the last one shorter.
public struct RunSplit: Codable, Hashable, Sendable {
    public var metres: Double
    public var seconds: Double

    public init(metres: Double, seconds: Double) {
        self.metres = metres
        self.seconds = seconds
    }
}

/// One run: its day, distance, time (nil when only distance was logged) and splits.
public struct RunInput: Codable, Hashable, Sendable {
    public var localDate: String
    public var metres: Double
    public var seconds: Double?
    public var splits: [RunSplit]

    public init(localDate: String, metres: Double, seconds: Double?, splits: [RunSplit] = []) {
        self.localDate = localDate
        self.metres = metres
        self.seconds = seconds
        self.splits = splits
    }
}

/// The unit splits and the fastest split are counted in: miles for a lifter
/// on pounds, kilometres on kilograms.
public enum RunUnit: String, Codable, Sendable {
    case mi, km

    public init(_ unit: WeightUnit) { self = unit == .pounds ? .mi : .km }

    public var metres: Double { self == .mi ? DistanceSymbol.metresPerMile : 1000 }
}

public struct RunRecord: Codable, Hashable, Sendable {
    public var value: Double
    public var localDate: String

    public init(value: Double, localDate: String) {
        self.value = value
        self.localDate = localDate
    }
}

public struct RunEffort: Codable, Hashable, Sendable {
    public enum Key: String, Codable, Sendable, CaseIterable {
        case fiveK = "5k"
        case tenK = "10k"
        case half

        public var metres: Double {
            switch self {
            case .fiveK: 5000
            case .tenK: 10_000
            case .half: 21_097.5
            }
        }

        /// "Fastest 5K".
        public var title: String {
            switch self {
            case .fiveK: "Fastest 5K"
            case .tenK: "Fastest 10K"
            case .half: "Fastest half marathon"
            }
        }
    }

    public var key: Key
    public var value: Double
    public var localDate: String
}

public struct RunRecords: Codable, Hashable, Sendable {
    /// Seconds for the fastest whole mile or km.
    public var fastestSplit: RunRecord?
    /// Seconds for each distance reached, at the best average pace of a run at least that long.
    public var efforts: [RunEffort]
    /// Metres.
    public var longest: RunRecord?
    /// Metres in one Monday-to-Sunday week; `localDate` is the Monday.
    public var mostWeek: RunRecord?

    /// A split this close to a whole unit counts as one: GPS rarely lands exactly.
    static let wholeSplit = 0.99

    /// Every record a set of runs holds. Runs can come in any order.
    public static func of(_ runs: [RunInput], unit: RunUnit) -> RunRecords {
        var efforts: [RunEffort] = []
        for key in RunEffort.Key.allCases {
            var best: RunRecord?
            for run in runs {
                guard let seconds = run.seconds, seconds > 0, run.metres >= key.metres else { continue }
                best = better(
                    best, RunRecord(value: (seconds / run.metres * key.metres).rounded(), localDate: run.localDate))
            }
            if let best { efforts.append(RunEffort(key: key, value: best.value, localDate: best.localDate)) }
        }
        var longest: RunRecord?
        for run in runs where run.metres > 0 {
            longest = better(longest, RunRecord(value: run.metres, localDate: run.localDate), most: true)
        }
        return RunRecords(
            fastestSplit: fastestSplit(runs, unit: unit), efforts: efforts, longest: longest, mostWeek: mostWeek(runs))
    }

    /// Seconds per mile or km over the whole run; nil without a time or distance.
    public static func pace(metres: Double, seconds: Double?, unit: RunUnit) -> Double? {
        guard let seconds, seconds > 0, metres > 0 else { return nil }
        return (seconds / metres * unit.metres).rounded()
    }

    /// The smaller value wins (or the larger, with `most`); a tie keeps the earlier day.
    private static func better(_ current: RunRecord?, _ next: RunRecord, most: Bool = false) -> RunRecord {
        guard let current else { return next }
        let beats = most ? next.value > current.value : next.value < current.value
        let ties = next.value == current.value && next.localDate < current.localDate
        return beats || ties ? next : current
    }

    private static func fastestSplit(_ runs: [RunInput], unit: RunUnit) -> RunRecord? {
        var best: RunRecord?
        for run in runs {
            let whole = run.splits.filter { $0.metres >= unit.metres * wholeSplit && $0.seconds > 0 }
            for split in whole {
                best = better(
                    best,
                    RunRecord(value: (split.seconds / split.metres * unit.metres).rounded(), localDate: run.localDate))
            }
            if whole.isEmpty, run.metres >= unit.metres * wholeSplit,
                let pace = pace(metres: run.metres, seconds: run.seconds, unit: unit)
            {
                best = better(best, RunRecord(value: pace, localDate: run.localDate))
            }
        }
        return best
    }

    private static func mostWeek(_ runs: [RunInput]) -> RunRecord? {
        var weeks: [String: Double] = [:]
        for run in runs { weeks[LocalDay.weekStart(run.localDate), default: 0] += run.metres }
        var best: RunRecord?
        for (monday, metres) in weeks where metres > 0 {
            best = better(best, RunRecord(value: roundHalfUp(metres * 10) / 10, localDate: monday), most: true)
        }
        return best
    }
}
