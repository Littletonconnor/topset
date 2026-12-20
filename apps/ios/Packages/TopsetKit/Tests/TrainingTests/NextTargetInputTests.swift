@testable import Training

// The shapes of sim-lifters.json, which DoubleProgressionTests and
// CalibrateLoadTests replay: the edge-case lifters' year, every call into the training math
// recorded with TypeScript's answer. Gyms and load steps are named once at the
// top and each case names one.
/// The recorded calls, grouped by kind; read by DoubleProgressionTests and CalibrateLoadTests.
enum NextTargetInputTests {
    struct Document: Decodable, Sendable {
        let gyms: [String: GymInput]
        let steps: [String: LoadSteps]
        let exercises: [String: CalibrationExercise]
        let lifters: [Lifter]
        let nextTarget: [NextTargetCase]
        let setToSet: [SetToSetCase]
        let layoff: [LayoffCase]
        let offDay: [OffDayCase]
        let warmups: [WarmUpCase]
        let calibration: [CalibrationCase]

        func gym(_ name: String) -> GymInput { gyms[name] ?? .standard }

        /// A lift's first `count` sessions, newest first, as the app passes a history.
        func history(_ lifter: String, _ lift: String, _ count: Int) -> [Exposure] {
            let sessions = lifters.first { $0.id == lifter }?.sessions[lift] ?? []
            return Array(sessions.prefix(count).reversed())
        }

        /// The lifter's unit: reasons are written in it.
        func unit(_ lifter: String) -> WeightUnit {
            lifters.first { $0.id == lifter }?.unit ?? .pounds
        }
    }

    struct Lifter: Decodable, Sendable {
        let id: String
        let about: String
        let unit: WeightUnit
        /// Each lift's sessions, oldest first.
        let sessions: [String: [Exposure]]
    }

    struct TargetInput: Decodable, Sendable {
        let rule: NextTargetTests.Rule
        let prescription: NextTargetTests.Prescription
        let exercise: NextTargetTests.Exercise
        let currentLoadLb: Double?
        let gym: String
        let steps: String
        let aiQuietDays: Int?
        let aiName: String?
        let calibrationState: CalibrationState?
        let pacePctPerWeek: Double?
    }

    struct NextTargetCase: Decodable, Sendable {
        let name: String
        let lifter: String
        let lift: String
        let sessions: Int
        let input: TargetInput
        let expected: NextTargetTests.Expected

        /// The call as the app makes it, with the history rebuilt from the lifter's sessions.
        func model(in document: Document) throws -> Training.NextTargetInput {
            Training.NextTargetInput(
                rule: try input.rule.model(),
                prescription: PrescriptionInput(
                    sets: input.prescription.sets, reps: input.prescription.reps, rpe: input.prescription.rpe,
                    target: try input.prescription.target.model()),
                loadingType: input.exercise.loadingType,
                tracking: input.exercise.tracking,
                history: document.history(lifter, lift, sessions),
                currentLoadLb: input.currentLoadLb,
                gym: document.gym(input.gym),
                steps: document.steps[input.steps] ?? .standard,
                aiQuietDays: input.aiQuietDays,
                aiName: input.aiName,
                calibrationState: input.calibrationState ?? .calibrated,
                pacePctPerWeek: input.pacePctPerWeek
            )
        }
    }

    struct Kit: Decodable, Sendable {
        let loadingType: LoadingType
        let gym: String
        let assisted: Bool
    }

    struct SetToSetCase: Decodable, Sendable {
        let name: String
        let input: InSessionTests.SetInputCase
        let kit: Kit
        let expected: InSession.Load
    }

    struct LayoffCase: Decodable, Sendable {
        let name: String
        let loadLb: Double
        let dates: SessionStartTests.Dates
        let kit: Kit
        let expected: InSession.Load
    }

    struct OffDayCase: Decodable, Sendable {
        let name: String
        let lift: SessionStartTests.Lift
        let firstSet: InSession.Rated
        let kit: Kit
        let expected: InSession.Load?
    }

    struct WarmUpCase: Decodable, Sendable {
        let name: String
        let workingLb: Double
        let reps: Int
        let loadingType: LoadingType
        let tracking: Tracking
        let mechanic: Mechanic
        let fromFloor: Bool
        let warm: Bool
        let calibrating: Bool
        let gym: String
        let expected: [WarmUps.Set]
    }

    struct CalibrationCase: Decodable, Sendable {
        let name: String
        let lifter: CalibrationLifter
        let asOf: String
        let sessions: [String: Int]
        let id: String
        let target: CalibrationTests.Target
        let gym: String
        let expected: CalibrationTests.Expected
    }
}

/// The lifter a case belongs to: its name starts with their id.
func lifterOf(_ name: String) -> String {
    String(name.split(separator: " · ").first ?? "")
}
