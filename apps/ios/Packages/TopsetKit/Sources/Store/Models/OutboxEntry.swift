import Foundation
import SwiftData

/// A change waiting to reach the server. Writes land here in the same save as
/// the change itself, so nothing is lost if the app dies before sync runs.
/// One entry per record: a newer change to the same workout replaces the
/// older entry, and sync sends the record as it stands then.
@Model
public final class OutboxEntry {
    public enum Kind: String, Codable, Sendable {
        case putSession = "put_session"
        case deleteSession = "delete_session"
        case acceptProposal = "accept_proposal"
        case rejectProposal = "reject_proposal"
        /// Every Health day not yet sent; one entry, whatever the number of days.
        case putMetrics = "put_metrics"
        /// Undo of a change only the server can reverse, such as a sent rejection. The record is the undone change.
        case undoChange = "undo_change"
        case putProgram = "put_program"
        case deleteProgram = "delete_program"
        case putExercise = "put_exercise"
        /// An exercise only an undone import used.
        case deleteExercise = "delete_exercise"
        /// The lifter's profile, settings and gyms: sent whole when they change.
        case putProfile = "put_profile"
        case putSettings = "put_settings"
        case putGym = "put_gym"
        case deleteGym = "delete_gym"
        /// The switches on one AI connection, and Disconnect, which revokes it on the server.
        case putConnection = "put_connection"
        case deleteConnection = "delete_connection"
        /// One message from Settings › Send feedback.
        case putFeedback = "put_feedback"
        /// Home: the layout and goals sent whole, a tap on an insight, and a dismissal lifted early.
        case putHomeLayout = "put_home_layout"
        case putGoal = "put_goal"
        case postInsightEvent = "post_insight_event"
        case deleteSuppression = "delete_suppression"
        /// Friends: record id "me".
        case putFriendSharing = "put_friend_sharing"
        /// The lifter's profile photo, for friends to see, and taking it back: record id "me".
        case putPhoto = "put_photo"
        case deletePhoto = "delete_photo"
        /// Record id: the friend's athlete id.
        case removeFriend = "remove_friend"
        case blockFriend = "block_friend"
        case unblockFriend = "unblock_friend"
        /// Record id "<friend id>:<report id>:<reason>".
        case reportFriend = "report_friend"
        /// Asking a friend's friend to be friends, and the answer to someone who asked. Record id: their athlete id.
        case askFriend = "ask_friend"
        case acceptFriendAsk = "accept_friend_ask"
        case declineFriendAsk = "decline_friend_ask"
        /// Challenges: record id, the challenge's id.
        case declineChallenge = "decline_challenge"
        case pauseChallenge = "pause_challenge"
        case leaveChallenge = "leave_challenge"
        /// Record id "<challenge id>:<kind>:<amount>:<when>", as `ChallengeGo` writes it.
        case playChallenge = "play_challenge"
        /// A challenge that starts itself, on or off: record id, its kind.
        case putAutomatic = "put_automatic"
        /// The same program with friends. Record id "<program id>:<link code>" for a link made and one started from.
        case putProgramLink = "put_program_link"
        case joinProgram = "join_program"
        /// Record id: the program's id.
        case leaveProgram = "leave_program"
        /// What a link looks like in Messages, and a link to a workout or a PR. Record id: the link's code; what goes
        /// up is its `LinkUpload`.
        case putLinkPicture = "put_link_picture"
        case putWorkoutLink = "put_workout_link"

        /// Sends go in this order, oldest first within each: the profile before
        /// everything, because the server keeps every other record under it and a
        /// new lifter's gym is saved in the same moment; an exercise before
        /// the program naming it, and a decision before the program upload that
        /// carries the version it wrote, so the server writes it under the
        /// phone's id instead of seeing a stranger.
        var order: Int {
            switch self {
            case .putProfile: 0
            case .putExercise, .putSettings, .putGym, .deleteGym, .putConnection, .deleteConnection,
                .putFeedback, .putHomeLayout, .putGoal, .postInsightEvent, .deleteSuppression, .putFriendSharing,
                .removeFriend, .blockFriend, .unblockFriend, .reportFriend, .askFriend, .acceptFriendAsk,
                .declineFriendAsk, .declineChallenge, .pauseChallenge, .leaveChallenge, .playChallenge, .putAutomatic,
                .putPhoto, .deletePhoto:
                1
            case .putSession, .deleteSession, .acceptProposal, .rejectProposal, .undoChange, .putMetrics: 2
            case .putProgram, .deleteProgram, .deleteExercise: 3
            case .putProgramLink, .joinProgram, .leaveProgram: 4
            // After the program link it belongs to. A workout's link needs only the profile, and is opened at once.
            case .putLinkPicture: 5
            case .putWorkoutLink: 1
            }
        }
    }

    /// "<kind>:<record id>", so a record has at most one entry.
    @Attribute(.unique) public var key: String
    var kindRaw: String
    public var recordID: String
    public var createdAt: Date
    public var attempts: Int
    /// Not before this time: backs off after failures.
    public var notBefore: Date
    /// Why the last try failed, a `Failure` raw value, for Settings › Sync.
    public var lastError: String?
    /// Bumped each time a newer change lands on this entry, so sync can tell
    /// whether the change it sent is still the latest.
    public var revision: Int

    public init(kind: Kind, recordID: String, at date: Date = .now) {
        key = "\(kind.rawValue):\(recordID)"
        kindRaw = kind.rawValue
        self.recordID = recordID
        createdAt = date
        attempts = 0
        notBefore = date
        revision = 0
    }

    public var kind: Kind { Kind(rawValue: kindRaw) ?? .putSession }

    /// Why the last try failed, sorted by what the lifter can do about it.
    public enum Failure: String, Sendable, Comparable {
        /// The server was busy or down; it retries on its own soon.
        case busy
        /// No connection; it sends once the phone is back online.
        case offline
        /// The server turned the change down; it tries again tomorrow.
        case refused

        private var rank: Int {
            switch self {
            case .busy: 0
            case .offline: 1
            case .refused: 2
            }
        }

        public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rank < rhs.rank }
    }

    /// Why the last try failed, or nil when nothing has failed yet.
    public var failure: Failure? { lastError.flatMap(Failure.init(rawValue:)) }
}

extension OutboxEntry.Kind {
    /// The upload a delete makes pointless, when one is still waiting.
    var supersedes: Self? {
        switch self {
        case .deleteSession: .putSession
        case .deleteGym: .putGym
        case .deleteConnection: .putConnection
        case .deleteProgram: .putProgram
        case .deleteExercise: .putExercise
        case .putPhoto: .deletePhoto
        case .deletePhoto: .putPhoto
        // The other way round both go up, in order: the friendship has ended either way.
        case .blockFriend: .unblockFriend
        default: nil
        }
    }
}
