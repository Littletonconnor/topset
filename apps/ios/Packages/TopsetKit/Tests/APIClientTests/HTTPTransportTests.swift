import Testing

@testable import APIClient

@Suite("HTTP transport")
struct HTTPTransportTests {
    @Test("the real transport can be made without touching the network")
    func makes() {
        _ = URLSessionTransport()
    }
}
