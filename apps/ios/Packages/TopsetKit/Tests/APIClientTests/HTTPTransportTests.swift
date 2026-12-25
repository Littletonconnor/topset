import Foundation
import Testing

@testable import APIClient

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

@Suite("HTTP transport")
struct HTTPTransportTests {
    @Test("the real transport can be made without touching the network")
    func makes() {
        _ = URLSessionTransport()
    }

    private func request(_ method: String) throws -> URLRequest {
        var request = URLRequest(url: try #require(URL(string: "https://api.example.test/v1/me")))
        request.httpMethod = method
        return request
    }

    @Test(
        "a read on a dead connection is asked again over a new one",
        arguments: [
            URLError.Code.timedOut, .networkConnectionLost,
        ])
    func asksAgain(code: URLError.Code) async throws {
        let read = try request("GET")
        var waits: [TimeInterval] = []
        let answer = try await URLSessionTransport.askingAgain(
            read, within: 60,
            first: { sent -> String in
                waits.append(sent.timeoutInterval)
                throw URLError(code)
            },
            again: { sent in
                waits.append(sent.timeoutInterval)
                return "answered"
            })
        #expect(answer == "answered")
        #expect(waits == [URLSessionTransport.patience, read.timeoutInterval])
    }

    @Test("a write is sent once, with its full wait")
    func writesOnce() async throws {
        let write = try request("PUT")
        var waits: [TimeInterval] = []
        await #expect(throws: URLError.self) {
            try await URLSessionTransport.askingAgain(
                write, within: 60,
                first: { sent -> String in
                    waits.append(sent.timeoutInterval)
                    throw URLError(.timedOut)
                }, again: { _ in "asked twice" })
        }
        #expect(waits == [write.timeoutInterval])
    }

    @Test(
        "a stop, being offline or a tap's short wait isn't asked again",
        arguments: [
            (URLError.Code.cancelled, 60.0), (.notConnectedToInternet, 60), (.timedOut, 5),
        ])
    func givesUp(code: URLError.Code, timeout: TimeInterval) async throws {
        let read = try request("GET")
        await #expect(throws: URLError.self) {
            try await URLSessionTransport.askingAgain(
                read, within: timeout, first: { _ -> String in throw URLError(code) }, again: { _ in "asked twice" })
        }
    }
}
