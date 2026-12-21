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
    /// `ChallengesRecord` as JSON; nil before the first read.
    var challengesData: Data?
    /// Results the lifter has seen, by result id, so each shows once.
    var seenResultsData: Data?
    /// `ClubsRecord` as JSON; nil before the first read.
    var clubsData: Data?
    /// `RunsTogetherRecord` as JSON; nil before the first read.
    var runsData: Data?
    /// `FriendsMonthRecord` as JSON; nil before the first read, or without friends.
    var monthData: Data?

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

    /// Changes whenever the tab, the challenges or the monthly groups change,
    /// so a screen can keep what it worked out from them until then.
    public var changeKey: Int {
        var hasher = Hasher()
        hasher.combine(tabData)
        hasher.combine(challengesData)
        hasher.combine(clubsData)
        return hasher.finalize()
    }

    public var challenges: ChallengesRecord {
        challengesData.flatMap { try? WireFormat.decoder().decode(ChallengesRecord.self, from: $0) } ?? .empty
    }

    public var clubs: ClubsRecord {
        clubsData.flatMap { try? WireFormat.decoder().decode(ClubsRecord.self, from: $0) } ?? .empty
    }

    func apply(_ clubs: ClubsRecord) {
        clubsData = (try? WireFormat.encoder().encode(clubs)) ?? clubsData
    }

    /// Ran with asks waiting on the lifter, and who they ran with.
    public var runsTogether: RunsTogetherRecord {
        runsData.flatMap { try? WireFormat.decoder().decode(RunsTogetherRecord.self, from: $0) } ?? .empty
    }

    /// Friends in last month, for the month recap.
    public var month: FriendsMonthRecord? {
        monthData.flatMap { try? WireFormat.decoder().decode(FriendsMonthRecord.self, from: $0) }
    }

    func apply(_ month: FriendsMonthRecord?) {
        monthData = month.flatMap { try? WireFormat.encoder().encode($0) }
    }

    func apply(_ runs: RunsTogetherRecord) {
        runsData = (try? WireFormat.encoder().encode(runs)) ?? runsData
    }

    /// Result ids already shown at the top of the tab.
    public var seenResults: Set<String> {
        seenResultsData.flatMap { try? WireFormat.decoder().decode(Set<String>.self, from: $0) } ?? []
    }

    /// Stores invites and running challenges soonest ending first, so the
    /// screens list them without sorting.
    func apply(_ challenges: ChallengesRecord) {
        var sorted = challenges
        sorted.invites.sort { ($0.endsOn, $0.id) < ($1.endsOn, $1.id) }
        sorted.running.sort { ($0.endsOn, $0.id) < ($1.endsOn, $1.id) }
        challengesData = (try? WireFormat.encoder().encode(sorted)) ?? challengesData
    }

    func markSeen(_ ids: Set<String>) {
        seenResultsData = try? WireFormat.encoder().encode(seenResults.union(ids))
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
