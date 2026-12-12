import Contracts
import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// Programs, custom exercises and undo. The phone holds every program and
/// sends what changed; it reads them back to restore or to pick up an
/// override an AI's auto-accepted adjustment made.
extension TopsetAPI {
    /// Undoes a change the server holds, logging the undo under the phone's id.
    public func undoChange(_ id: ChangeID, undoID: ChangeID) async throws {
        try await send(.undoChange(id: id.rawValue), body: DecisionIDs(changeID: undoID))
    }

    /// Every program on the server, with its versions and overrides.
    public func programs() async throws -> [ProgramRecord] {
        try await fetch(.listPrograms, as: ProgramList.self).programs
    }

    /// Creates or updates a program. Idempotent: what the server has is skipped.
    public func putProgram(_ upload: ProgramUpload) async throws {
        try await send(.putProgram(id: upload.id.rawValue), body: upload)
    }

    /// Deletes a program. One the server never saw counts as deleted.
    public func deleteProgram(_ id: ProgramID) async throws {
        try await send(.deleteProgram(id: id.rawValue), alsoAccepting: [404])
    }

    /// The lifter's custom exercises.
    public func customExercises() async throws -> [CustomExerciseRecord] {
        try await fetch(.listExercises, as: CustomExerciseList.self).exercises
    }

    /// Deletes a custom exercise. One the server doesn't have counts as deleted.
    public func deleteExercise(_ id: CustomExerciseID) async throws {
        try await send(.deleteExercise(id: id.rawValue), alsoAccepting: [404])
    }

    /// Creates or replaces a custom exercise. Idempotent.
    public func putExercise(_ exercise: CustomExerciseRecord) async throws {
        try await send(.putExercise(id: exercise.id.rawValue), body: exercise)
    }
}
