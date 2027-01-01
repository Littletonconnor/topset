import APIClient
import Contracts
import Foundation
import Synchronization
import Testing

@testable import Store

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

@MainActor
@Suite("Passkey on the account")
struct PasskeyBookTests {
    /// Supabase with one account's passkeys. `fails` makes every call answer 500.
    final class Server: HTTPTransport {
        struct Contents {
            var keys: [String] = []
            var fails = false
        }

        let contents = Mutex(Contents())

        func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
            let url = request.url ?? URL(filePath: "/")
            let (status, body) = contents.withLock { contents -> (Int, String) in
                if contents.fails { return (500, "{}") }
                switch (request.httpMethod, url.lastPathComponent) {
                case ("GET", _): return (200, "[\(contents.keys.joined(separator: ","))]")
                case ("DELETE", _):
                    contents.keys = []
                    return (200, "{}")
                case (_, "options"):
                    return (
                        200,
                        #"{"challenge_id":"c","options":{"challenge":"AQ","rp":{"id":"t"},"user":{"id":"AQ","name":"d"}}}"#
                    )
                default:
                    contents.keys = [#"{"id":"pk-1","friendly_name":"iCloud Keychain"}"#]
                    return (200, contents.keys[0])
                }
            }
            guard let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            else { throw APIError.notHTTP }
            return (Data(body.utf8), response)
        }
    }

    final class Sheet: PasskeySheet {
        var closes = false
        func make(for challenge: PasskeyChallenge) async throws(SignInError) -> NewPasskey? {
            closes ? nil : NewPasskey(credentialID: Data([1]), clientData: Data([2]), attestation: Data([3]))
        }
        func sign(_ challenge: PasskeyChallenge) async throws(SignInError) -> SignedPasskey? { nil }
        func forget(_ credentialID: Data, domain: String) async {}
    }

    let server = Server()
    let sheet = Sheet()
    let book: PasskeyBook

    init() async throws {
        let issuer = try #require(URL(string: "https://auth.invalid/auth/v1"))
        let account = AccountSession(
            api: AuthAPI(issuer: issuer, publishableKey: "k", transport: server),
            vault: SupabaseSignInTests.MemoryVault())
        await account.signedIn(
            AuthSession(
                accessToken: "at", refreshToken: "rt", expiresAt: .now + 3600, userID: "u", email: "d@example.com"))
        book = PasskeyBook(account: account, sheet: sheet)
    }

    @Test("nothing shows until the account has answered")
    func load() async {
        #expect(book.state == .unknown)
        server.contents.withLock { $0.fails = true }
        await book.load()
        #expect(book.state == .unknown)
        #expect(book.problem == nil)
        server.contents.withLock { $0.fails = false }
        await book.load()
        #expect(book.state == .none)
    }

    @Test("adding one shows it, and removing it offers another")
    func addAndRemove() async {
        await book.add()
        #expect(book.state == .added(Passkey(id: "pk-1", name: "iCloud Keychain")))
        await book.remove()
        #expect(book.state == .none)
        #expect(server.contents.withLock { $0.keys.isEmpty })
    }

    @Test("closing the sheet changes nothing, and a failed try says why")
    func unfinished() async {
        await book.load()
        sheet.closes = true
        await book.add()
        #expect(book.state == .none)
        #expect(book.problem == nil)
        server.contents.withLock { $0.fails = true }
        await book.add()
        #expect(book.problem == .offline)
        #expect(!book.isBusy)
    }
}
