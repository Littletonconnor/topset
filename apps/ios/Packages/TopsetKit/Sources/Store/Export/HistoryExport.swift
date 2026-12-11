import Contracts
import Foundation
import SwiftData
import Training

/// The lifter's data, out of the app: everything as JSON, or every logged set
/// as CSV that a spreadsheet opens and Import reads back.
@MainActor
public struct HistoryExport {
    let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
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
            metrics: all(BodyMetric.self).compactMap(\.record),
            reports: all(SavedReport.self).map(Self.report)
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

    /// File names for the share sheet: "topset-2026-12-11.json".
    public static func fileName(_ fileExtension: String, at date: Date = .now) -> String {
        "topset-\(LocalDate.string(for: date)).\(fileExtension)"
    }

    private func finishedWorkouts() -> [Workout] {
        let status = Workout.Status.completed.rawValue
        let descriptor = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.statusRaw == status }, sortBy: [SortDescriptor(\.startedAt)])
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
