import Contracts
import Foundation
import SwiftData
import os

private let modelLog = Logger(subsystem: "app.topset.Topset", category: "proposals")

/// An AI draft waiting for the lifter, kept on the phone as the server sent
/// it, so the review screen opens instantly and works offline.
@Model
public final class Proposal {
    public enum Kind: String, Codable, Sendable {
        case newProgram = "new_program"
        case programChange = "program_change"
        case sessionAdjustment = "session_adjustment"
    }

    /// "prp_" and a ULID, from the server.
    @Attribute(.unique) public var id: String
    var kindRaw: String
    var statusRaw: String
    public var title: String
    public var reason: String
    /// "Claude".
    public var authorName: String
    public var createdAt: Date
    public var expiresAt: Date
    /// When the lifter accepted or rejected it on this phone.
    public var decidedAt: Date?
    /// The server's record, as JSON. Read through `record`.
    var recordData: Data

    public init(_ record: ProposalRecord) {
        id = record.id.rawValue
        kindRaw = Self.kind(of: record).rawValue
        statusRaw = record.status.rawValue
        title = record.title
        reason = record.reason
        authorName = record.author.name
        createdAt = record.createdAt
        expiresAt = record.expiresAt
        recordData = Diagnostics.attempt { try WireFormat.encoder().encode(record) } ?? Data()
    }

    public var kind: Kind { Kind(rawValue: kindRaw) ?? .programChange }

    public var status: ProposalRecord.Status {
        get { ProposalRecord.Status(rawValue: statusRaw) ?? .expired }
        set { statusRaw = newValue.rawValue }
    }

    /// Waiting for the lifter, and not past its date.
    public func isPending(now: Date = .now) -> Bool {
        status == .pending && expiresAt > now
    }

    public var record: ProposalRecord? {
        do {
            return try WireFormat.decoder().decode(ProposalRecord.self, from: recordData)
        } catch {
            modelLog.fault("A proposal did not decode: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "proposal.decode")
            return nil
        }
    }

    /// Changes whenever the stored draft does, so a view can tell a revised
    /// draft from the one it already read without decoding it.
    public var revision: Int { recordData.hashValue }

    /// Your note when you rejected it, kept in the record until it reaches the server.
    public var decisionNote: String? { record?.decisionNote }

    func setDecisionNote(_ note: String?) {
        guard var copy = record else { return }
        copy.decisionNote = note
        recordData = Diagnostics.attempt { try WireFormat.encoder().encode(copy) } ?? recordData
    }

    /// Takes a newer copy from the server.
    func update(from record: ProposalRecord) {
        var record = record
        if record.decisionNote == nil { record.decisionNote = decisionNote }
        take(record.status.rawValue, at: \.statusRaw)
        take(record.title, at: \.title)
        take(record.reason, at: \.reason)
        take(record.expiresAt, at: \.expiresAt)
        take(Diagnostics.attempt { try WireFormat.encoder().encode(record) } ?? recordData, at: \.recordData)
    }

    static func kind(of record: ProposalRecord) -> Kind {
        switch record.payload {
        case .newProgram: .newProgram
        case .programChange: .programChange
        case .sessionAdjustment: .sessionAdjustment
        }
    }
}

extension Proposal {
    /// A session adjustment for this date and day, such as your AI's change
    /// to the workout you're in. Reads the record, so call it on a short list.
    public func adjusts(localDate: String, dayKey: String?) -> Bool {
        guard kind == .sessionAdjustment, case .sessionAdjustment(let adjustment)? = record?.payload else {
            return false
        }
        return adjustment.date == localDate && (adjustment.dayKey == nil || adjustment.dayKey == dayKey)
    }
}
