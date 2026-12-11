import Contracts
import Foundation
import SwiftData

/// An AI app the lifter connected through Topset's MCP server. The server
/// makes it when the lifter approves the sign-in; the phone keeps a copy to
/// show and to hold the lifter's per-connection choices. Mirrors
/// `AiConnection` in packages/schema/src/audit.ts.
@Model
public final class AIConnection {
    /// "con_" and a ULID, the server's.
    @Attribute(.unique) public var id: String
    var clientRaw: String
    /// "Claude". Used in every attribution.
    public var displayName: String
    /// Accept one-off changes to today's workout without asking. Programs
    /// always need the lifter. Off by default; offered once after connecting.
    public var autoAcceptSessionTweaks = false
    /// Whether the auto-accept offer was shown, so it is offered only once.
    public var offeredAutoAccept = false
    /// Lets this AI read health data (the health:read scope). Off by default.
    public var sharesHealth = false
    public var connectedAt: Date
    public var lastUsedAt: Date?
    /// Disconnected. Its history stays attributed.
    public var revokedAt: Date?

    public init(
        id: String = ConnectionID().rawValue, client: AIClient, displayName: String? = nil, at date: Date = .now
    ) {
        self.id = id
        clientRaw = client.rawValue
        self.displayName = displayName ?? client.name
        connectedAt = date
    }

    public var client: AIClient { AIClient(rawValue: clientRaw) ?? .other }
    public var isActive: Bool { revokedAt == nil }
}
