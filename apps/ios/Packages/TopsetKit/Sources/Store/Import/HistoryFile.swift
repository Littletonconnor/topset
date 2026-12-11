import Foundation

/// Workouts read from another app's export: Strong, Hevy, or a CSV with one
/// row per set (Topset's own export reads back in). Reading is pure, so it
/// runs off the main actor and is tested without a database.
public struct HistoryFile: Sendable {
    public enum Source: String, Sendable, CaseIterable {
        case strong
        case hevy
        case csv

        public var title: String {
            switch self {
            case .strong: "Strong"
            case .hevy: "Hevy"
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
    }

    public struct Workout: Sendable, Equatable {
        public var name: String
        public var startedAt: Date
        public var endedAt: Date?
        public var note: String?
        public var exercises: [Exercise]
    }

    public struct Summary: Sendable, Equatable {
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
    }

    public let source: Source
    public let workouts: [Workout]
    /// Rows left out because they hold no rep-based set.
    public let skippedRows: Int

    /// True when the file does not say its unit (Strong's export doesn't), so
    /// the lifter is asked which their app used.
    public let needsUnit: Bool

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
        let rows = HistoryCSV.rows(text)
        guard let header = rows.first else { throw .empty }
        guard let columns = Columns(header: header) else { throw .unknownFormat }
        guard rows.count > 1 else { throw .empty }
        var builder = Builder(columns: columns, unit: columns.unit ?? unit, timeZone: timeZone)
        for row in rows.dropFirst() { builder.add(row) }
        return HistoryFile(
            source: columns.source, workouts: builder.workouts(), skippedRows: builder.skipped,
            needsUnit: columns.unit == nil)
    }
}
