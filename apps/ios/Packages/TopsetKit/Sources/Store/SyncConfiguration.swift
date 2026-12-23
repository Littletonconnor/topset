import APIClient
import Contracts
import Foundation

/// Where the app syncs to and as whom. Until the lifter signs in there is
/// none, and the outbox simply keeps every change on the phone, ready to send.
public struct SyncConfiguration: Sendable {
    public var baseURL: URL
    /// Hands out a fresh access token for each pass.
    public var account: AccountSession
    public var athleteID: AthleteID

    public init(baseURL: URL, account: AccountSession, athleteID: AthleteID) {
        self.baseURL = baseURL
        self.account = account
        self.athleteID = athleteID
    }

    /// The API, signed in with a token good for at least another minute.
    func api() async throws(AuthError) -> TopsetAPI {
        TopsetAPI(baseURL: baseURL, token: try await account.accessToken(), onAnswer: Diagnostics.request)
    }

    /// The API for the few taps that wait on the server (starting or
    /// accepting a challenge): offline answers at once and any request gives
    /// up after 10 seconds, instead of sync's wait for a network.
    func interactiveAPI() async throws(AuthError) -> TopsetAPI {
        TopsetAPI(
            baseURL: baseURL, token: try await account.accessToken(),
            transport: URLSessionTransport(waitsForConnectivity: false, timeout: Self.interactiveTimeout),
            onAnswer: Diagnostics.request)
    }

    /// Seconds a tap that waits on the server waits at most.
    static let interactiveTimeout: TimeInterval = 10
}
