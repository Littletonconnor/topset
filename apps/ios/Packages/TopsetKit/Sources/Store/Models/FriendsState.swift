import Contracts
import Foundation
import SwiftData

/// The Friends tab as the server last sent it, the lifter's friend link and
/// what they share: one row, so the tab opens from the phone at once
/// (RFC 0008). Sync replaces it on every pass; a tap changes it first and
/// queues the change.
@Model
public final class FriendsState {
    /// Always "friends".
    @Attribute(.unique) public var id: String
    /// `FriendsTabRecord` as JSON.
    var tabData: Data
    public var linkCode: String?
    public var linkURL: String?
    /// `FriendSharingRecord` as JSON; nil reads as the defaults.
    var sharingData: Data?
    /// Whether the tab bar shows Friends: kept apart from the tab so a launch
    /// never flickers while the tab decodes.
    public var hasFriends: Bool
    public var updatedAt: Date

    public static let rowID = "friends"

    init(at date: Date) {
        id = Self.rowID
        tabData = (try? WireFormat.encoder().encode(FriendsTabRecord.empty)) ?? Data("{}".utf8)
        hasFriends = false
        updatedAt = date
    }

    public var tab: FriendsTabRecord {
        (try? WireFormat.decoder().decode(FriendsTabRecord.self, from: tabData)) ?? .empty
    }

    public var sharing: FriendSharingRecord {
        sharingData.flatMap { try? WireFormat.decoder().decode(FriendSharingRecord.self, from: $0) } ?? .defaults
    }

    public var link: FriendLinkRecord? {
        guard let linkCode, let linkURL else { return nil }
        return FriendLinkRecord(code: linkCode, url: linkURL)
    }

    func apply(_ tab: FriendsTabRecord, at date: Date) {
        tabData = (try? WireFormat.encoder().encode(tab)) ?? tabData
        hasFriends = tab.people.contains { !$0.me }
        updatedAt = date
    }

    func apply(_ sharing: FriendSharingRecord) {
        sharingData = try? WireFormat.encoder().encode(sharing)
    }

    func apply(_ link: FriendLinkRecord) {
        linkCode = link.code
        linkURL = link.url
    }
}

/// One friend's page as the server last sent it, kept so it opens at once.
@Model
public final class FriendPageState {
    /// The friend's athlete id.
    @Attribute(.unique) public var id: String
    /// `FriendPageRecord` as JSON.
    var pageData: Data
    public var updatedAt: Date

    init(_ page: FriendPageRecord, at date: Date) {
        id = page.friend.athleteID
        pageData = (try? WireFormat.encoder().encode(page)) ?? Data()
        updatedAt = date
    }

    public var page: FriendPageRecord? {
        try? WireFormat.decoder().decode(FriendPageRecord.self, from: pageData)
    }

    func apply(_ page: FriendPageRecord, at date: Date) {
        pageData = (try? WireFormat.encoder().encode(page)) ?? pageData
        updatedAt = date
    }
}
