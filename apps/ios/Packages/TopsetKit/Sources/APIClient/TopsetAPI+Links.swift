import Contracts
import Foundation

/// What a link looks like in Messages, and links to workouts.
extension TopsetAPI {
    /// Sets the picture of the lifter's friend link or of a program they sent. Throws
    /// `APIError.rejected(status: 404, …)` once the link no longer works.
    public func putLinkPicture(_ jpeg: Data, code: String) async throws {
        try await send(.putLinkPicture(code: code), body: PhotoSpecRecord(jpeg: jpeg))
    }

    /// Makes a link to a workout or a PR, under the code the phone chose. Idempotent.
    public func putWorkoutLink(_ link: WorkoutLinkSpecRecord, code: String) async throws {
        try await send(.putWorkoutLink(code: code), body: link)
    }
}
