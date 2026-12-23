import Foundation
import SwiftData

/// One friend's profile photo, kept on the phone so their face shows at once
/// and offline. Sync replaces it when its version changes, and deletes it
/// when they stop showing it or are no longer a friend.
@Model
public final class FriendPhotoState {
    /// The friend's athlete id.
    @Attribute(.unique) public var id: String
    public var version: String
    /// A small square JPEG.
    public var jpeg: Data

    init(id: String, version: String, jpeg: Data) {
        self.id = id
        self.version = version
        self.jpeg = jpeg
    }
}
