import Contracts
import Foundation

/// An AI app the lifter connected through Topset's MCP server. The server
/// makes it when the lifter approves the sign-in; the phone pulls it from
/// GET /v1/connections and sends back the switches the lifter sets. Stored
/// fields are generated from `AiConnection` in packages/schema/src/audit.ts.
extension AIConnection {
    /// A connection the phone knows of before the server has sent it, as in tests.
    public convenience init(
        id: String = ConnectionID().rawValue, client: AIClient, displayName: String? = nil, at date: Date = .now
    ) {
        self.init(id: id)
        clientRaw = client.rawValue
        self.displayName = displayName ?? client.name
        connectedAt = date
    }

    public var client: AIClient { AIClient(rawValue: clientRaw) ?? .other }
    public var isActive: Bool { revokedAt == nil }

    /// Accept one-off changes to today's workout without asking. Programs
    /// always need the lifter. Off by default; offered once after connecting.
    public var autoAcceptSessionTweaks: Bool {
        get { autoAcceptRaw == "session_adjustments" }
        set { autoAcceptRaw = newValue ? "session_adjustments" : "off" }
    }

    /// What the lifter granted at sign-in, as the schema spells it: "health:read".
    public var scopes: [String] { scopesRaw }
}
