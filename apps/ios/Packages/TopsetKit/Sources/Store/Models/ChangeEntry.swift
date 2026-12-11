import Contracts
import Foundation
import SwiftData

/// One line in the change log: who changed what, and when. Append-only; an
/// undo is a new entry that points at the one it undid.
@Model
public final class ChangeEntry {
    public enum Action: String, Codable, Sendable {
        /// A program started: built by you, or an AI's accepted draft.
        case programCreated = "program.created"
        /// A new version: your edit, or an AI's accepted change.
        case versionCreated = "version.created"
        case proposalRejected = "proposal.rejected"
        /// A session adjustment accepted: that week's override.
        case adjustmentAccepted = "adjustment.accepted"
        case programEnded = "program.ended"
        /// "This week only": one session changed for one week.
        case overrideAdded = "override.added"
        case undone = "change.reverted"
    }

    /// "chg_" and a ULID.
    @Attribute(.unique) public var id: String
    public var at: Date
    /// "You", "Claude".
    public var actorName: String
    var actionRaw: String
    /// "Claude: version 4".
    public var title: String
    /// "Added lateral raises to Push A · you accepted".
    public var detail: String
    public var programID: String?
    public var proposalID: String?
    /// The version that was live before, and the one this change made.
    public var beforeVersion: Int?
    public var afterVersion: Int?
    /// The program this one replaced as active, so undoing a new program brings it back.
    public var replacedProgramID: String?
    /// The override this change added, for "This week only" and accepted session adjustments.
    public var overrideID: String?
    public var revertedAt: Date?
    public var revertOf: String?
    /// When the server stored this entry under its id, so a later upload
    /// leaves it out and an undo there names the same change.
    public var sentAt: Date?

    public init(
        action: Action,
        actorName: String,
        title: String,
        detail: String,
        programID: String? = nil,
        proposalID: String? = nil,
        beforeVersion: Int? = nil,
        afterVersion: Int? = nil,
        at date: Date = .now
    ) {
        id = ChangeID().rawValue
        at = date
        self.actorName = actorName
        actionRaw = action.rawValue
        self.title = title
        self.detail = detail
        self.programID = programID
        self.proposalID = proposalID
        self.beforeVersion = beforeVersion
        self.afterVersion = afterVersion
    }

    public var action: Action { Action(rawValue: actionRaw) ?? .undone }

    /// Undo shows on changes that can go back and have not already.
    public var isUndoable: Bool {
        guard revertedAt == nil else { return false }
        switch action {
        case .programCreated, .versionCreated, .proposalRejected, .overrideAdded: return true
        case .adjustmentAccepted: return overrideID != nil
        case .programEnded, .undone: return false
        }
    }
}
