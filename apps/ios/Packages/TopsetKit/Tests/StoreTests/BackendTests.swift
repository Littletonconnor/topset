import Foundation
import Testing

@testable import Store

@Suite("Backend")
struct BackendTests {
    @Test("the privacy policy, terms and help are served by the API, where Welcome and About link")
    func legalPages() throws {
        let backend = try #require(Backend.production)
        #expect(backend.privacy.absoluteString == "https://mcp.gettopset.app/privacy")
        #expect(backend.terms.absoluteString == "https://mcp.gettopset.app/terms")
        #expect(backend.support.absoluteString == "https://mcp.gettopset.app/support")
    }
}
