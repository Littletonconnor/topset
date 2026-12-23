import Contracts
import Foundation

/// Profile photos between friends. Only the lifter's own session reaches them; no AI does.
extension TopsetAPI {
    /// Which friends show a photo, and the version of each.
    public func friendPhotos() async throws -> FriendPhotosRecord {
        try await fetch(.getFriendPhotos, as: FriendPhotosRecord.self)
    }

    /// A friend's photo, or the lifter's own. Throws `APIError.rejected(status: 404, …)` when there is none to see.
    public func friendPhoto(of id: String) async throws -> FriendPhotoRecord {
        try await fetch(.getFriendPhoto(id: id), as: FriendPhotoRecord.self)
    }

    /// Shows the lifter's photo to their friends.
    public func putPhoto(_ jpeg: Data) async throws {
        try await send(.putPhoto, body: PhotoSpecRecord(jpeg: jpeg))
    }

    /// Stops showing it, and deletes it from the server.
    public func deletePhoto() async throws {
        try await send(.deletePhoto)
    }
}
