import Contracts
import Foundation
import SwiftData

/// The Friends tab as the server last sent it, the lifter's friend link and
/// what they share: one row, so the tab opens from the phone at once
/// (RFC 0008). Sync reads it on every pass and writes only what changed; a tap changes it first and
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
    /// When the tab last changed, not when it was last read.
    public var updatedAt: Date
    /// `ChallengesRecord` as JSON; nil before the first read.
    var challengesData: Data?
    /// Results the lifter has seen, by result id, so each shows once.
    var seenResultsData: Data?
    /// `RunsTogetherRecord` as JSON; nil before the first read.
    var runsData: Data?
    /// `FriendsMonthRecord` as JSON; nil before the first read, or without friends.
    var monthData: Data?
    /// `FriendLeaderboardRecord` as JSON; nil before the first read, or without friends.
    var leaderboardData: Data?
    /// `AutomaticChallengesRecord` as JSON; nil before the first read, or without friends.
    var automaticData: Data?
    /// Records the lifter took from a friend and hasn't seen the page for, by record id.
    public internal(set) var takenRecords: [String] = []
    /// A `PhotoChoice` raw value.
    private var photoChoiceRaw: String = "undecided"
    /// When the lifter was first told that friends will see their weights; nil before, and once friends do.
    var weightsToldAt: Date?
    /// When the lifter was first told that friends of friends can find them; nil before, and once they can or can't.
    var findableToldAt: Date?
    /// When the lifter was first told that everyone can find them by name; nil before, and once they can or can't.
    var listedToldAt: Date?
    /// `FindPeopleRecord` as JSON; nil before the first read, and while Find people is off for this lifter.
    var peopleData: Data?
    /// How many lifters use Topset, kept apart from the list so You never reads the list to say it. Nil as the list is.
    public internal(set) var lifters: Int?
    /// Goes up by one whenever the tab, the list of people, or the challenges
    /// are written, so a screen can keep what it worked out from them until then.
    public internal(set) var version: Int = 0

    public static let rowID = "friends"

    /// Whether friends see the lifter's profile photo.
    public enum PhotoChoice: String, Sendable {
        /// No photo picked yet, or one from before friends could see it.
        case undecided
        case shown, hidden
    }

    public internal(set) var photoChoice: PhotoChoice {
        get { PhotoChoice(rawValue: photoChoiceRaw) ?? .undecided }
        set { photoChoiceRaw = newValue.rawValue }
    }

    init(at date: Date) {
        id = Self.rowID
        tabData = Diagnostics.attempt { try WireFormat.encoder().encode(FriendsTabRecord.empty) } ?? Data("{}".utf8)
        hasFriends = false
        updatedAt = date
    }

    public var tab: FriendsTabRecord {
        RecordReader.read(FriendsTabRecord.self, from: tabData) ?? .empty
    }

    public var sharing: FriendSharingRecord {
        sharingData.flatMap { data in
            RecordReader.read(FriendSharingRecord.self, from: data)
        } ?? .defaults
    }

    /// The switches as the server last sent them or the lifter set them; nil before either.
    public var knownSharing: FriendSharingRecord? { sharingData == nil ? nil : sharing }

    /// Weights go to friends with every lift. Someone who kept them off while there was a switch for it is
    /// told before theirs show.
    public var tellsAboutWeights: Bool { hasFriends && holdsWeightsBack }

    /// The lifter shares their lifts, but not yet the weights that go with them.
    public var holdsWeightsBack: Bool {
        guard let known = knownSharing else { return false }
        return known.strength && !known.weights
    }

    /// The lifter hasn't been told on any phone that friends of friends can find them, so nobody does yet.
    /// One thing is told at a time, and weights come first.
    public var tellsAboutFriendsOfFriends: Bool {
        guard hasFriends, let known = knownSharing else { return false }
        return known.friendsOfFriends == .untold && !tellsAboutWeights
    }

    /// Whether the next friend added will see the lifter's lifts, and so their weights. Until the phone has
    /// read the switches it is yes, because that is how a new account starts.
    public static func nextFriendSeesWeights(_ state: FriendsState?) -> Bool {
        state?.knownSharing?.strength ?? true
    }

    public var link: FriendLinkRecord? {
        guard let linkCode, let linkURL else { return nil }
        return FriendLinkRecord(code: linkCode, url: linkURL)
    }

    func apply(_ tab: FriendsTabRecord, at date: Date) {
        guard let latest = Diagnostics.attempt({ try WireFormat.encoder().encode(tab) }), latest != tabData else {
            return
        }
        tabData = latest
        hasFriends = tab.people.contains { !$0.me }
        updatedAt = date
        version &+= 1
    }

    public var challenges: ChallengesRecord {
        challengesData.flatMap { data in
            RecordReader.read(ChallengesRecord.self, from: data)
        } ?? .empty
    }

    /// Ran with asks waiting on the lifter, and who they ran with.
    public var runsTogether: RunsTogetherRecord {
        runsData.flatMap { data in
            RecordReader.read(RunsTogetherRecord.self, from: data)
        } ?? .empty
    }

    /// Friends in last month, for the month recap.
    public var month: FriendsMonthRecord? {
        monthData.flatMap { data in
            RecordReader.read(FriendsMonthRecord.self, from: data)
        }
    }

    func apply(_ month: FriendsMonthRecord?) {
        take(
            month.flatMap { value in Diagnostics.attempt { try WireFormat.encoder().encode(value) } }, at: \.monthData)
    }

    /// Everyone's trophies, records, weeks and new bests, best first where they rank.
    public var leaderboard: FriendLeaderboardRecord? {
        leaderboardData.flatMap { data in
            RecordReader.read(FriendLeaderboardRecord.self, from: data)
        }
    }

    func apply(_ leaderboard: FriendLeaderboardRecord?) {
        let latest = leaderboard.flatMap { value in
            Diagnostics.attempt { try WireFormat.encoder().encode(value) }
        }
        guard latest != leaderboardData else { return }
        let old = self.leaderboard
        // A record a friend has since taken back is no news.
        let held = Set(
            (leaderboard?.records ?? []).filter { $0.entries.first?.athleteID == Self.me(leaderboard) }.map(\.id))
        let news = old.flatMap { leaderboard?.taken(since: $0) } ?? []
        takenRecords = takenRecords.filter { held.contains($0) && !news.contains($0) } + news
        leaderboardData = latest
        version &+= 1
    }

    /// The page for a record they took has been read, so whatever shows it lets go.
    func sawRecord(_ id: String) {
        takenRecords.removeAll { $0 == id }
        version &+= 1
    }

    private static func me(_ leaderboard: FriendLeaderboardRecord?) -> String? {
        leaderboard?.people.first(where: \.me)?.athleteID
    }

    func apply(_ runs: RunsTogetherRecord) {
        take(Diagnostics.attempt { try WireFormat.encoder().encode(runs) } ?? runsData, at: \.runsData)
    }

    /// Result ids already shown at the top of the tab.
    public var seenResults: Set<String> {
        seenResultsData.flatMap { data in
            RecordReader.read(Set<String>.self, from: data)
        } ?? []
    }

    /// Stores invites and running challenges soonest ending first, so the
    /// screens list them without sorting.
    func apply(_ challenges: ChallengesRecord) {
        var sorted = challenges
        sorted.invites.sort { ($0.endsOn, $0.id) < ($1.endsOn, $1.id) }
        sorted.running.sort { ($0.endsOn, $0.id) < ($1.endsOn, $1.id) }
        guard let latest = Diagnostics.attempt({ try WireFormat.encoder().encode(sorted) }), latest != challengesData
        else { return }
        challengesData = latest
        version &+= 1
    }

    func markSeen(_ ids: Set<String>) {
        seenResultsData = Diagnostics.attempt { try WireFormat.encoder().encode(seenResults.union(ids)) }
        version &+= 1
    }

    /// A result that a late sync turned round is news again, for the hours it still can.
    func forgetTurned(from old: ChallengesRecord, to new: ChallengesRecord) {
        let was = Dictionary(old.past.map { ($0.id, $0.outcome) }) { first, _ in first }
        let turned = new.past.filter { result in was[result.id].map { $0 != result.outcome } ?? false }.map(\.id)
        guard !seenResults.isDisjoint(with: turned) else { return }
        seenResultsData = Diagnostics.attempt { try WireFormat.encoder().encode(seenResults.subtracting(turned)) }
        version &+= 1
    }

    func apply(_ sharing: FriendSharingRecord) {
        take(Diagnostics.attempt { try WireFormat.encoder().encode(sharing) }, at: \.sharingData)
    }

    func apply(_ link: FriendLinkRecord) {
        take(link.code, at: \.linkCode)
        take(link.url, at: \.linkURL)
    }
}

/// One friend's page as the server last sent it, kept so it opens at once.
@Model
public final class FriendPageState {
    /// The friend's athlete id.
    @Attribute(.unique) public var id: String
    /// `FriendPageRecord` as JSON.
    var pageData: Data
    /// When the page last changed, not when it was last read.
    public var updatedAt: Date

    init(_ page: FriendPageRecord, at date: Date) {
        id = page.friend.athleteID
        pageData = Diagnostics.attempt { try WireFormat.encoder().encode(page) } ?? Data()
        updatedAt = date
    }

    public var page: FriendPageRecord? {
        RecordReader.read(FriendPageRecord.self, from: pageData)
    }

    func apply(_ page: FriendPageRecord, at date: Date) {
        guard let latest = Diagnostics.attempt({ try WireFormat.encoder().encode(page) }), latest != pageData else {
            return
        }
        pageData = latest
        updatedAt = date
    }
}
