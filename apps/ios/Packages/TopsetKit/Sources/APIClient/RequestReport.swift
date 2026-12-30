import Foundation

/// How one request to the API went, for the app's logs. It names the endpoint
/// as the contract does, never the address, which carries record ids.
public struct RequestReport: Sendable, Equatable {
    /// The header the server reads `reference` from, and answers with. Every answer Topset's server makes carries
    /// it, refusals too, so one without it came from something else.
    public static let header = "X-Topset-Request"

    /// Random, made for this request alone. The server logs it too, so a
    /// failure here and its line there can be read together.
    public let reference: String
    public let method: String
    /// The endpoint's name in the contract, such as "putSession".
    public let endpoint: String
    /// The HTTP status, or nil when no answer came.
    public let status: Int?
    /// The network's own code when no answer came: -1009 is offline, -1001 a timeout.
    public let networkCode: Int?
    public let ms: Double
    /// Whether the answer was one the contract calls a success.
    public let succeeded: Bool

    public init(
        reference: String, method: String, endpoint: String, status: Int?, networkCode: Int?, ms: Double,
        succeeded: Bool
    ) {
        self.reference = reference
        self.method = method
        self.endpoint = endpoint
        self.status = status
        self.networkCode = networkCode
        self.ms = ms
        self.succeeded = succeeded
    }
}

extension Route {
    /// The case's name without its ids: `putSession(id: "ses_...")` is "putSession".
    var name: String { String("\(self)".prefix { $0 != "(" }) }
}
