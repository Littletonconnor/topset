import Contracts
import Foundation
import SwiftData
import os

private let modelLog = Logger(subsystem: "app.topset.Topset", category: "programs")

/// One planned session changed for one week only: the lifter's "This week
/// only", or an AI's session adjustment they accepted. It writes no version;
/// the session applies it when it starts. Undo sets `deletedAt`, so the
/// server hears of it too.
@Model
public final class SessionOverride {
    /// "ovr_" and a ULID.
    @Attribute(.unique) public var id: String
    /// The program week, 1-based.
    public var week: Int
    public var dayKey: String
    /// The changes as JSON, in the schema's shape. Read through `changes`.
    var changesData: Data
    /// The accepted session adjustment it came from; nil for the lifter's own.
    public var proposalID: String?
    public var createdAt: Date
    public var deletedAt: Date?
    /// When the server last stored it; nil while a change waits to reach it.
    public var sentAt: Date?
    public var program: Program?

    public init(
        id: String = SessionOverrideID().rawValue,
        week: Int,
        dayKey: String,
        changes: [AdjustOp],
        proposalID: String? = nil,
        at date: Date = .now
    ) {
        self.id = id
        self.week = week
        self.dayKey = dayKey
        changesData = Diagnostics.attempt { try WireFormat.encoder().encode(changes) } ?? Data()
        self.proposalID = proposalID
        createdAt = date
    }

    /// Applied in order when the session starts.
    public var changes: [AdjustOp] {
        do {
            return try WireFormat.decoder().decode([AdjustOp].self, from: changesData)
        } catch {
            modelLog.fault("An override did not decode: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "session-override.decode")
            return []
        }
    }

    public var isActive: Bool { deletedAt == nil }

    /// As the server stores it, or nil when its id is not a valid one.
    var record: SessionOverrideRecord? {
        guard let id = SessionOverrideID(rawValue: id) else { return nil }
        return SessionOverrideRecord(
            id: id, week: week, dayKey: dayKey, changes: changes,
            proposalID: proposalID.flatMap { ProposalID(rawValue: $0) },
            createdAt: createdAt, deletedAt: deletedAt)
    }
}
