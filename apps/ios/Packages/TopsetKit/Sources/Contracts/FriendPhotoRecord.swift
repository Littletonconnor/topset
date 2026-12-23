import Foundation

// Profile photos between friends: packages/schema/src/friendPhotos.ts.

/// Which friends show a photo, and the version of each: GET /v1/friends/photos.
public struct FriendPhotosRecord: Codable, Hashable, Sendable {
    public struct Version: Codable, Hashable, Sendable {
        public var athleteID: String
        public var version: String

        enum CodingKeys: String, CodingKey {
            case version
            case athleteID = "athlete_id"
        }
    }

    /// The lifter's own photo as friends see it; nil when they show none.
    public var mine: Version?
    public var friends: [Version]
}

/// One photo: GET /v1/friends/{id}/photo.
public struct FriendPhotoRecord: Codable, Hashable, Sendable {
    /// Made from the bytes, so it changes only with the picture.
    public var version: String
    public var jpeg: Data

    enum CodingKeys: String, CodingKey {
        case version
        case jpeg = "jpeg_base64"
    }
}

/// PUT /v1/friends/photo's body.
public struct PhotoSpecRecord: Codable, Hashable, Sendable {
    public var jpeg: Data

    enum CodingKeys: String, CodingKey {
        case jpeg = "jpeg_base64"
    }

    public init(jpeg: Data) {
        self.jpeg = jpeg
    }
}
