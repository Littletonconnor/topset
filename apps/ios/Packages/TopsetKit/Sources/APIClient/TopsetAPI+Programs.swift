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
        let body = DecisionIDs(changeID: undoID)
        try await send(post("v1/changes/\(id.rawValue)/undo", body: body), accepting: [200])
    }

    /// Every program on the server, with its versions and overrides.
    public func programs() async throws -> [ProgramRecord] {
        let data = try await send(request(path: "v1/programs", method: "GET"), accepting: [200])
        return try WireFormat.decoder().decode(ProgramList.self, from: data).programs
    }

    /// Creates or updates a program. Idempotent: what the server has is skipped.
    public func putProgram(_ upload: ProgramUpload) async throws {
        var request = request(path: "v1/programs/\(upload.id.rawValue)", method: "PUT")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try WireFormat.encoder().encode(upload)
        try await send(request, accepting: [204])
    }

    /// The lifter's custom exercises.
    public func customExercises() async throws -> [CustomExerciseRecord] {
        let data = try await send(request(path: "v1/exercises", method: "GET"), accepting: [200])
        return try WireFormat.decoder().decode(CustomExerciseList.self, from: data).exercises
    }

    /// Creates or replaces a custom exercise. Idempotent.
    public func putExercise(_ exercise: CustomExerciseRecord) async throws {
        var request = request(path: "v1/exercises/\(exercise.id.rawValue)", method: "PUT")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try WireFormat.encoder().encode(exercise)
        try await send(request, accepting: [204])
    }
}
