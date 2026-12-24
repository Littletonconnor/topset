import Contracts
import Foundation
import SwiftData

/// Friends on one lift as the server last sent them, kept so switching to a
/// friend in History draws at once.
@Model
public final class FriendLiftsState {
    /// The exercise's id.
    @Attribute(.unique) public var id: String
    /// `FriendLiftsRecord` as JSON.
    var liftsData: Data
    /// When they last changed, not when they were last read.
    public var updatedAt: Date

    init(_ lifts: FriendLiftsRecord, at date: Date) {
        id = lifts.exerciseID
        liftsData = Diagnostics.attempt { try WireFormat.encoder().encode(lifts) } ?? Data()
        updatedAt = date
    }

    public var lifts: FriendLiftsRecord? {
        Diagnostics.attempt { try WireFormat.decoder().decode(FriendLiftsRecord.self, from: liftsData) }
    }

    func apply(_ lifts: FriendLiftsRecord, at date: Date) {
        guard let latest = Diagnostics.attempt({ try WireFormat.encoder().encode(lifts) }), latest != liftsData else {
            return
        }
        liftsData = latest
        updatedAt = date
    }
}
