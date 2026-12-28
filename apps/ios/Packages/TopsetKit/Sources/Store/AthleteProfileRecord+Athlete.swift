import Contracts
import Foundation
import Training

extension AthleteProfileRecord {
    /// What PUT /v1/me sends for the lifter on this phone. The contract needs a
    /// name and a session length, which signing up doesn't ask, so those
    /// fall back to "Lifter" and an hour.
    init(athlete: Athlete) {
        let name = athlete.displayName.trimmingCharacters(in: .whitespaces)
        self.init(
            displayName: name.isEmpty ? Self.placeholderName : String(name.prefix(40)),
            tz: athlete.tz,
            experience: athlete.experience.rawValue,
            goal: athlete.goal.rawValue,
            basicsAnswered: athlete.basicsAnswered,
            goalNote: athlete.goalNote.flatMap { $0.isEmpty ? nil : String($0.prefix(280)) },
            schedule: Schedule(
                days: athlete.trainingDays.map(\.rawValue),
                sessionMinutes: min(240, max(10, athlete.sessionMinutes ?? 60))),
            constraints: athlete.limits.map { Constraint(area: $0.area, note: $0.note, since: $0.since) },
            exerciseNotes: athlete.exerciseNotes.sorted { $0.key < $1.key }.prefix(500).map {
                ExerciseNote(exerciseID: $0.key, note: $0.value)
            },
            bodyweightLb: athlete.bodyweightLb,
            birthYear: athlete.birthYear,
            sex: athlete.sexRaw
        )
    }
}
