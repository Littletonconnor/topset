import Foundation
import SwiftData

/// What a link shows, on its way to the server: its picture, and for a workout or a PR the words on its page. It is
/// saved with the outbox entry that sends it, so a link sent out of signal still gets both. A friend link's stays
/// once sent, without the picture, to say whose name is on it.
@Model
public final class LinkUpload {
    /// The code in the link.
    @Attribute(.unique) public var code: String
    /// The JPEG, or a workout link's `WorkoutLinkSpecRecord` as JSON. Empty once sent.
    var body: Data
    /// The name on a friend link's picture; empty for any other link.
    var name: String

    init(code: String, body: Data, name: String = "") {
        self.code = code
        self.body = body
        self.name = name
    }
}
