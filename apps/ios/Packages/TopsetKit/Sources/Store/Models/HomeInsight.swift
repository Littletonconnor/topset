import Contracts
import Foundation
import SwiftData

/// One finding a connected AI posted to Home, copied from the server. The
/// lifter's taps change it here at once and reach the server as events.
@Model
public final class HomeInsight {
    /// "ins_…".
    @Attribute(.unique) public var id: String
    /// The server's `InsightRecord` as JSON, as it last arrived.
    var recordData: Data
    var statusRaw: String
    public var pinned: Bool
    public var createdAt: Date
    public var updatedAt: Date
    /// Not now: out of the stack until this time, on this phone only.
    public var hiddenUntil: Date?
    /// When the lifter first saw it, so `seen` is sent once.
    public var seenAt: Date?
    /// The answer the lifter tapped on a Question, before the server echoes it.
    public var answer: String?

    init(_ record: InsightRecord) {
        id = record.id.rawValue
        recordData = Diagnostics.attempt { try WireFormat.encoder().encode(record) } ?? Data()
        statusRaw = record.status.rawValue
        pinned = record.pinned
        createdAt = record.createdAt
        updatedAt = record.updatedAt
        answer = record.question?.answer
    }

    public var record: InsightRecord? {
        Diagnostics.attempt { try WireFormat.decoder().decode(InsightRecord.self, from: recordData) }
    }

    public var status: InsightRecord.Status {
        get { InsightRecord.Status(rawValue: statusRaw) ?? .active }
        set { statusRaw = newValue.rawValue }
    }

    /// In the AI stack now: active, not pinned, not put away for today.
    public func isStacked(at date: Date) -> Bool {
        status == .active && !pinned && (hiddenUntil.map { $0 <= date } ?? true)
    }

    /// Takes the server's copy, keeping the lifter's own changes that have not reached it yet.
    func update(from record: InsightRecord, keepingLocal: Bool) {
        take(Diagnostics.attempt { try WireFormat.encoder().encode(record) } ?? recordData, at: \.recordData)
        take(record.updatedAt, at: \.updatedAt)
        guard !keepingLocal else { return }
        take(record.status.rawValue, at: \.statusRaw)
        take(record.pinned, at: \.pinned)
        take(record.question?.answer ?? answer, at: \.answer)
    }
}
