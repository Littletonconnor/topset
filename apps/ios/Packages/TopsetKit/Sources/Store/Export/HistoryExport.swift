import Contracts
import Foundation
import SwiftData
import Training

/// The lifter's data, out of the app: every logged set as CSV that a
/// spreadsheet opens and Import reads back, or everything as JSON. A range
/// limits the workouts, body measurements and reports; programs, gyms,
/// settings and the lifter's own exercises always come along so the file
/// reads on its own.
@MainActor
public struct HistoryExport {
    let context: ModelContext
    let range: DateInterval?

    /// - Parameter range: the dates to export, nil for all time.
    public init(context: ModelContext, range: DateInterval? = nil) {
        self.context = context
        self.range = range
    }

    /// What an export would hold: counted from the phone's own data.
    public struct Summary: Equatable, Sendable {
        public var workouts: Int
        public var sets: Int
        public var first: Date?
        public var last: Date?

        public init(workouts: Int, sets: Int, first: Date?, last: Date?) {
            self.workouts = workouts
            self.sets = sets
            self.first = first
            self.last = last
        }
    }

    /// The workouts and logged sets in the range, and the first and last
    /// dates. Walks the relationships unsorted: order doesn't change a count.
    public func summary() -> Summary {
        let workouts = finishedWorkouts()
        let sets = workouts.reduce(0) { total, workout in
            total + workout.exercises.reduce(0) { $0 + $1.sets.count(where: \.isLogged) }
        }
        return Summary(
            workouts: workouts.count, sets: sets, first: workouts.first?.startedAt, last: workouts.last?.startedAt)
    }

    /// When the lifter last finished a workout, in any range: what an empty
    /// range points them to.
    public func lastWorkout() -> Date? {
        let status = Workout.Status.completed.rawValue
        var descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw == status }, sortBy: [SortDescriptor(\.startedAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first?.startedAt
    }

    /// Everything, as one JSON document.
    public func json(at date: Date = .now) throws -> Data {
        let athlete = Profile(context: context).current()
        let athleteID = athlete.flatMap { AthleteID(rawValue: $0.id) } ?? AthleteID()
        let file = ExportFile(
            exportedAt: date,
            athlete: athlete.map(AthleteProfileRecord.init(athlete:)),
            settings: athlete?.preferences.flatMap(SettingsRecord.init(preferences:)),
            gyms: all(Gym.self).compactMap(GymRecord.init(gym:)),
            customExercises: all(CustomExercise.self).compactMap(\.record),
            sessions: finishedWorkouts().compactMap { SessionRecord(workout: $0, athleteID: athleteID) },
            programs: all(Program.self).map(Self.program),
            metrics: all(BodyMetric.self).filter { covers($0.measuredAt) }.compactMap(\.record),
            reports: all(SavedReport.self).filter(inRange).map(Self.report)
        )
        let encoder = WireFormat.encoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        return try encoder.encode(file)
    }

    /// One row per logged set, oldest first. The header names the unit.
    public func csv() -> String {
        var lines = [Self.header.joined(separator: ",")]
        for workout in finishedWorkouts() {
            let started = workout.startedAt.formatted(.iso8601)
            let ended = workout.endedAt?.formatted(.iso8601) ?? ""
            for exercise in workout.orderedExercises {
                for (index, set) in exercise.orderedSets.filter(\.isLogged).enumerated() {
                    let fields = [
                        started, ended, workout.name, exercise.exerciseID, exercise.name, String(index + 1),
                        set.type.rawValue, set.loadLb.map(Self.number) ?? "", set.reps.map(String.init) ?? "",
                        set.rpe.map(Self.number) ?? "",
                    ]
                    lines.append(fields.map(Self.quoted).joined(separator: ","))
                }
            }
        }
        return lines.joined(separator: "\n") + "\n"
    }

    static let header = [
        "started_at", "ended_at", "workout", "exercise_id", "exercise", "set", "type", "load_lb", "reps", "rpe",
    ]

    /// File names for the share sheet: "topset-2026-12-11.json" for all time,
    /// "topset-2026-12.csv" for one month, "topset-2026-09-to-2026-12.csv" for several.
    public static func fileName(
        _ fileExtension: String, range: DateInterval? = nil, at date: Date = .now, calendar: Calendar = .current
    ) -> String {
        guard let range else { return "topset-\(LocalDate.string(for: date, calendar: calendar)).\(fileExtension)" }
        let first = month(range.start, calendar: calendar)
        let last = month(range.end.addingTimeInterval(-1), calendar: calendar)
        let span = first == last ? first : "\(first)-to-\(last)"
        return "topset-\(span).\(fileExtension)"
    }

    private static func month(_ date: Date, calendar: Calendar) -> String {
        String(LocalDate.string(for: date, calendar: calendar).prefix(7))
    }

    private func covers(_ date: Date) -> Bool {
        guard let range else { return true }
        return date >= range.start && date < range.end
    }

    /// A report belongs to the range when its period starts inside it.
    private func inRange(_ report: SavedReport) -> Bool {
        guard let range else { return true }
        let calendar = Calendar.current
        let from = LocalDate.string(for: range.start, calendar: calendar)
        let until = LocalDate.string(for: range.end, calendar: calendar)
        return report.periodFrom >= from && report.periodFrom < until
    }

    private func finishedWorkouts() -> [Workout] {
        let status = Workout.Status.completed.rawValue
        let start = range?.start ?? .distantPast
        let end = range?.end ?? .distantFuture
        let descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw == status && $0.startedAt >= start && $0.startedAt < end },
            sortBy: [SortDescriptor(\.startedAt)])
        return (try? context.fetch(descriptor)) ?? []
    }

    private func all<Model: PersistentModel>(_: Model.Type) -> [Model] {
        (try? context.fetch(FetchDescriptor<Model>())) ?? []
    }

    private static func program(_ program: Program) -> ExportFile.Program {
        let ordered = program.versions.sorted { $0.number < $1.number }
        let versions = ordered.enumerated().compactMap { index, version in
            version.record(parent: index > 0 ? ordered[index - 1] : nil)
        }
        return ExportFile.Program(
            id: program.id, name: program.name, goal: program.goal.rawValue, status: program.status.rawValue,
            startedOn: program.startedOn, versions: versions)
    }

    private static func report(_ report: SavedReport) -> ExportFile.Report {
        ExportFile.Report(
            id: report.id, kind: report.kind.rawValue, period: report.periodLabel, headline: report.headline,
            carryForward: report.carryForward, next: report.next)
    }

    /// "185" or "182.5": no trailing ".0".
    static func number(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(value)
    }

    /// A CSV field, quoted when it holds a comma, quote or line break.
    static func quoted(_ field: String) -> String {
        guard field.contains(where: { [",", "\"", "\n", "\r"].contains($0) }) else { return field }
        return "\"" + field.replacing("\"", with: "\"\"") + "\""
    }
}
