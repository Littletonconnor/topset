import Foundation
import LinkPresentation
import Testing

@testable import DesignSystem

@MainActor
@Suite("A link in the share sheet")
struct LinkShareSheetTests {
    @Test("its title is on it before the page has loaded")
    func metadata() throws {
        let url = try #require(URL(string: "https://mcp.gettopset.app/p/7K3M9Q2X5V"))
        let item = LinkItem(SharedLink(url: url, title: "Train Strength and Size with me"))
        // The sheet itself needs a booted simulator, so this reads what it is handed.
        #expect(item.metadata.title == "Train Strength and Size with me")
        #expect(item.metadata.url == url)
    }
}
