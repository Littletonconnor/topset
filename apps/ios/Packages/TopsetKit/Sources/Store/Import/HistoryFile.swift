import Foundation

/// Workouts read from another app's export: MacroFactor (an Excel workbook
/// or CSV), Strong, Hevy, Fitbod, or a CSV with one row per set (Topset's own export reads back in). Reading is pure, so it
/// runs off the main actor and is tested without a database.
public struct HistoryFile: Sendable {
    public enum Source: String, Sendable, CaseIterable {
        case macroFactor = "macrofactor"
        case strong
        case hevy
        case fitbod
        case csv

        public var title: String {
            switch self {
            case .macroFactor: "MacroFactor"
            case .strong: "Strong"
            case .hevy: "Hevy"
            case .fitbod: "Fitbod"
            case .csv: "CSV"
            }
        }
    }

    /// The unit a file's weights are in. Strong's export has no unit column,
    /// so the lifter says which their app used; Topset stores pounds.
    public enum Unit: String, Sendable, CaseIterable {
        case pounds
        case kilograms

        static let poundsPerKilogram = 2.204_622_621_8

        func pounds(_ value: Double) -> Double {
            switch self {
            case .pounds: value
            case .kilograms: (value * Self.poundsPerKilogram * 10).rounded() / 10
            }
        }
    }

    public struct LoggedSet: Sendable, Equatable {
        public var isWarmup: Bool
        public var loadLb: Double?
        public var reps: Int
        public var rpe: Double?
    }

    public struct Exercise: Sendable, Equatable {
        public var name: String
        /// A catalog slug, when the file came from Topset and names one.
        public var exerciseID: String?
        public var sets: [LoggedSet]
        /// "A" for lifts done in turn as a superset, the same letter in one workout.
        public var superset: String?
    }

    public struct Workout: Sendable, Equatable {
        public var name: String
        public var startedAt: Date
        public var endedAt: Date?
        public var note: String?
        public var exercises: [Exercise]
    }

    public struct Summary: Sendable, Hashable {
        public var workouts: Int
        public var sets: Int
        /// Rows left out: timed or distance sets, and rows with no reps.
        public var skippedRows: Int
        public var firstDate: String
        public var lastDate: String
    }

    public enum Problem: Error, Equatable {
        /// The file has no rows after its header.
        case empty
        /// The header matches none of the formats Topset reads.
        case unknownFormat
        /// A spreadsheet with no sheet of sets, such as MacroFactor's
        /// nutrition-only export.
        case noWorkoutSheet
    }

    public let source: Source
    public let workouts: [Workout]
    /// Rows left out because they hold no rep-based set.
    public let skippedRows: Int

    /// True when the file does not say its unit (Strong's export doesn't), so
    /// the lifter is asked which their app used.
    public let needsUnit: Bool

    /// The unit the file's own loads give away when its header doesn't say:
    /// kilograms when enough loads exist only in kilograms (61.25, a 14 kg
    /// dumbbell). Round loads such as 45, 135 and 225 are common in both units,
    /// so they settle nothing and a file of them gets nil.
    public let unitFromLoads: Unit?

    init(source: Source, workouts: [Workout], skippedRows: Int, needsUnit: Bool, unitFromLoads: Unit? = nil) {
        self.source = source
        self.workouts = workouts
        self.skippedRows = skippedRows
        self.needsUnit = needsUnit
        self.unitFromLoads = unitFromLoads
    }

    /// The same file with only some of its workouts.
    func keeping(_ kept: [Workout]) -> HistoryFile {
        HistoryFile(
            source: source, workouts: kept, skippedRows: skippedRows, needsUnit: needsUnit,
            unitFromLoads: unitFromLoads)
    }

    public func summary(calendar: Calendar = .current) -> Summary {
        let dates = workouts.map(\.startedAt).sorted()
        return Summary(
            workouts: workouts.count,
            sets: workouts.reduce(0) { total, workout in total + workout.exercises.reduce(0) { $0 + $1.sets.count } },
            skippedRows: skippedRows,
            firstDate: dates.first.map { LocalDate.string(for: $0, calendar: calendar) } ?? "",
            lastDate: dates.last.map { LocalDate.string(for: $0, calendar: calendar) } ?? ""
        )
    }

    /// Reads an export. Dates without a zone are read in `timeZone`, the zone
    /// the lifter trained in.
    public static func read(_ text: String, unit: Unit = .pounds, timeZone: TimeZone = .current) throws(Problem)
        -> HistoryFile
    {
        try read(rows: HistoryCSV.rows(Self.repaired(text)), unit: unit, timeZone: timeZone)
    }

    static func read(rows: [[String]], unit: Unit, timeZone: TimeZone) throws(Problem) -> HistoryFile {
        guard let header = rows.first else { throw .empty }
        guard let columns = Columns(header: header) else { throw .unknownFormat }
        guard rows.count > 1 else { throw .empty }
        var builder = Builder(columns: columns, unit: columns.unit ?? unit, timeZone: timeZone)
        for row in rows.dropFirst() { builder.add(row) }
        let workouts = columns.source == .fitbod ? Self.merged(builder.workouts()) : builder.workouts()
        return HistoryFile(
            source: columns.source, workouts: workouts, skippedRows: builder.skipped,
            needsUnit: columns.unit == nil, unitFromLoads: columns.unit == nil ? builder.loads.unit : nil)
    }

    /// Undoes UTF-8 read as Latin-1 and written out again, which MacroFactor's
    /// export does: the byte-order mark shows up as "ï»¿" and "°" as "Â°". Only
    /// a file with that mark is touched, so a correctly encoded one is kept.
    static func repaired(_ text: String) -> String {
        guard text.contains("ï»¿"),
            let bytes = text.data(using: .isoLatin1) ?? text.data(using: .windowsCP1252),
            let fixed = String(data: bytes, encoding: .utf8)
        else { return text }
        return fixed
    }

    /// Fitbod stamps sets, not workouts, so sets less than three hours after
    /// a workout's first set join it.
    static func merged(_ workouts: [Workout]) -> [Workout] {
        var out: [Workout] = []
        for workout in workouts.sorted(by: { $0.startedAt < $1.startedAt }) {
            guard var last = out.last, workout.startedAt.timeIntervalSince(last.startedAt) < 3 * 3600 else {
                out.append(workout)
                continue
            }
            for exercise in workout.exercises {
                if let index = last.exercises.firstIndex(where: { $0.name == exercise.name }) {
                    last.exercises[index].sets.append(contentsOf: exercise.sets)
                } else {
                    last.exercises.append(exercise)
                }
            }
            last.endedAt = [last.endedAt, workout.endedAt, workout.startedAt].compactMap(\.self).max()
            out[out.count - 1] = last
        }
        return out
    }
}
