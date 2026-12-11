import Contracts
import Foundation

/// Everything Topset holds for the lifter, as one JSON file: the shapes the
/// API uses, so the file reads the same as the server's records.
struct ExportFile: Encodable {
    struct Program: Encodable {
        var id: String
        var name: String
        var goal: String
        var status: String
        var startedOn: String
        var versions: [ProgramVersionRecord]

        enum CodingKeys: String, CodingKey {
            case id, name, goal, status, versions
            case startedOn = "started_on"
        }
    }

    struct Report: Encodable {
        var id: String
        var kind: String
        var period: String
        var headline: String
        var carryForward: [String]
        var next: String

        enum CodingKeys: String, CodingKey {
            case id, kind, period, headline, next
            case carryForward = "carry_forward"
        }
    }

    /// Lets a later Topset tell this file's shape from newer ones.
    var format = "topset-export"
    var version = 1
    var exportedAt: Date
    var athlete: AthleteProfileRecord?
    var settings: SettingsRecord?
    var gyms: [GymRecord]
    var customExercises: [CustomExerciseRecord]
    var sessions: [SessionRecord]
    var programs: [Program]
    var metrics: [MetricRecord]
    var reports: [Report]

    enum CodingKeys: String, CodingKey {
        case format, version, athlete, settings, gyms, sessions, programs, metrics, reports
        case exportedAt = "exported_at"
        case customExercises = "custom_exercises"
    }
}
