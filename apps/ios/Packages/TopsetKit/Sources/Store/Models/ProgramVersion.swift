import Contracts
import Foundation
import SwiftData
import os

private let modelLog = Logger(subsystem: "app.topset.Topset", category: "programs")

/// A frozen snapshot of a program's plan: "version 4". Never edited; a change
/// writes the next number, and undo writes one with older content.
@Model
public final class ProgramVersion {
    /// "ver_" and a ULID.
    @Attribute(.unique) public var id: String
    /// 1, 2, 3 …: numbers only go up, even on undo.
    public var number: Int
    public var createdAt: Date
    /// "You", "Claude".
    public var authorName: String
    /// "Added lateral raises to Push A".
    public var summary: String
    /// Why, in the AI's words, when an AI made it.
    public var reason: String?
    /// Earlier weeks keep the older version.
    public var effectiveFromWeek: Int
    /// The lifter changed an AI's draft before accepting it.
    public var editedByUser: Bool
    public var proposalID: String?
    /// When the server stored this version, so later uploads leave it out.
    public var sentAt: Date?
    /// The plan as JSON, in the schema's shape. Read through `plan`.
    var planData: Data
    public var program: Program?

    public init(
        id: String = VersionID().rawValue,
        number: Int,
        plan: ProgramSpec,
        authorName: String,
        summary: String,
        reason: String? = nil,
        effectiveFromWeek: Int = 1,
        editedByUser: Bool = false,
        proposalID: String? = nil,
        at date: Date = .now
    ) {
        self.id = id
        self.number = number
        createdAt = date
        self.authorName = authorName
        self.summary = summary
        self.reason = reason
        self.effectiveFromWeek = effectiveFromWeek
        self.editedByUser = editedByUser
        self.proposalID = proposalID
        planData = Self.encode(plan)
    }

    /// The whole plan: name, weeks, deload, progression and days.
    public var plan: ProgramSpec {
        do {
            return try WireFormat.decoder().decode(ProgramSpec.self, from: planData)
        } catch {
            modelLog.fault("A program version did not decode: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "program-version.decode")
            return ProgramSpec(name: program?.name ?? "Program", goal: "general", weeks: 1, days: [])
        }
    }

    static func encode(_ plan: ProgramSpec) -> Data {
        Diagnostics.attempt { try WireFormat.encoder().encode(plan) } ?? Data()
    }
}
