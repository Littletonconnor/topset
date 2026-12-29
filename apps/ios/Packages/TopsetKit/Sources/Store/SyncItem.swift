import Foundation
import SwiftData

/// One waiting change as Settings › Sync lists it: what it is in plain
/// words, when it changed and how its last try went.
public struct SyncItem: Identifiable, Equatable, Sendable {
    public enum State: Equatable, Sendable {
        /// Due now or soon; nothing has failed.
        case sending
        /// The last try had no connection.
        case offline
        /// The server was busy; it retries on its own.
        case retrying
        /// The server turned it down.
        case refused
    }

    public let id: String
    /// "Push day", "Settings", "Apple Health".
    public let title: String
    /// "Workout", "Program"; nil when the title says it all.
    public let kind: String?
    public let changedAt: Date
    public let state: State

    public init(id: String, title: String, kind: String?, changedAt: Date, state: State) {
        self.id = id
        self.title = title
        self.kind = kind
        self.changedAt = changedAt
        self.state = state
    }

    /// Every waiting change, in the order given (Settings › Sync queries them newest first).
    @MainActor
    public static func items(_ entries: [OutboxEntry], in context: ModelContext) -> [SyncItem] {
        entries.map { item(for: $0, in: context) }
    }

    @MainActor
    static func item(for entry: OutboxEntry, in context: ModelContext) -> SyncItem {
        let (title, kind) = words(for: entry, in: context)
        let state: State =
            switch entry.failure {
            case nil: .sending
            case .offline: .offline
            case .busy: .retrying
            case .refused: .refused
            }
        return SyncItem(id: entry.key, title: title, kind: kind, changedAt: entry.createdAt, state: state)
    }

    @MainActor
    private static func words(for entry: OutboxEntry, in context: ModelContext) -> (String, String?) {
        let id = entry.recordID
        switch entry.kind {
        case .putSession:
            return (workoutName(id, in: context) ?? String(localized: "Workout"), String(localized: "Workout"))
        case .deleteSession: return (String(localized: "Deleted workout"), nil)
        case .acceptProposal:
            return (draftTitle(id, in: context) ?? String(localized: "AI draft"), String(localized: "Accepted"))
        case .rejectProposal:
            return (draftTitle(id, in: context) ?? String(localized: "AI draft"), String(localized: "Rejected"))
        case .undoChange: return (String(localized: "Undo"), nil)
        case .putProgram:
            return (programName(id, in: context) ?? String(localized: "Program"), String(localized: "Program"))
        case .deleteProgram: return (String(localized: "Deleted program"), nil)
        case .putExercise:
            return (exerciseName(id, in: context) ?? String(localized: "Exercise"), String(localized: "Your exercise"))
        case .deleteExercise: return (String(localized: "Removed exercise"), nil)
        case .putMetrics: return (String(localized: "Apple Health"), nil)
        case .putProfile: return (String(localized: "Profile"), nil)
        case .putSettings: return (String(localized: "Settings"), nil)
        case .putGym: return (gymTitle(id, in: context) ?? String(localized: "Gym"), String(localized: "Gym"))
        case .deleteGym: return (String(localized: "Removed gym"), nil)
        case .putConnection: return (String(localized: "AI connection"), nil)
        case .deleteConnection: return (String(localized: "Disconnected AI"), nil)
        case .putFeedback: return (String(localized: "Feedback"), nil)
        case .putHomeLayout: return (String(localized: "Today layout"), nil)
        case .putGoal: return (String(localized: "Goal"), nil)
        case .putFriendSharing: return (String(localized: "What friends see"), nil)
        case .putPhoto, .deletePhoto: return (String(localized: "Profile photo"), nil)
        case .removeFriend: return (String(localized: "Removed friend"), nil)
        case .blockFriend, .reportFriend: return (String(localized: "Blocked friend"), nil)
        case .unblockFriend: return (String(localized: "Unblocked"), nil)
        case .askFriend: return (String(localized: "Friend request"), nil)
        case .acceptFriendAsk, .declineFriendAsk: return (String(localized: "Friend request answered"), nil)
        case .declineChallenge: return (String(localized: "Challenge declined"), nil)
        case .pauseChallenge: return (String(localized: "Challenge paused"), nil)
        case .playChallenge: return (String(localized: "Challenge"), nil)
        case .putAutomatic: return (String(localized: "Automatic challenges"), nil)
        case .leaveChallenge: return (String(localized: "Left challenge"), nil)
        case .putProgramLink: return (String(localized: "Program link"), nil)
        case .putLinkPicture: return (String(localized: "Link preview"), nil)
        case .putWorkoutLink: return (String(localized: "Workout link"), nil)
        case .joinProgram: return (String(localized: "Program with a friend"), nil)
        case .leaveProgram: return (String(localized: "Stopped training together"), nil)
        case .postInsightEvent, .deleteSuppression: return (String(localized: "Today"), nil)
        }
    }

    @MainActor
    private static func workoutName(_ id: String, in context: ModelContext) -> String? {
        first(FetchDescriptor<Workout>(predicate: #Predicate { $0.id == id }), in: context).flatMap {
            nonEmpty($0.name)
        }
    }

    @MainActor
    private static func draftTitle(_ id: String, in context: ModelContext) -> String? {
        first(FetchDescriptor<Proposal>(predicate: #Predicate { $0.id == id }), in: context).flatMap {
            nonEmpty($0.title)
        }
    }

    @MainActor
    private static func programName(_ id: String, in context: ModelContext) -> String? {
        first(FetchDescriptor<Program>(predicate: #Predicate { $0.id == id }), in: context).flatMap {
            nonEmpty($0.name)
        }
    }

    @MainActor
    private static func exerciseName(_ id: String, in context: ModelContext) -> String? {
        first(FetchDescriptor<CustomExercise>(predicate: #Predicate { $0.id == id }), in: context)
            .flatMap { nonEmpty($0.name) }
    }

    @MainActor
    private static func gymTitle(_ id: String, in context: ModelContext) -> String? {
        first(FetchDescriptor<Gym>(predicate: #Predicate { $0.id == id }), in: context).flatMap { nonEmpty($0.name) }
    }

    @MainActor
    private static func first<Model: PersistentModel>(_ descriptor: FetchDescriptor<Model>, in context: ModelContext)
        -> Model?
    {
        var descriptor = descriptor
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }

    private static func nonEmpty(_ text: String) -> String? {
        let text = text.trimmingCharacters(in: .whitespaces)
        return text.isEmpty ? nil : text
    }
}
