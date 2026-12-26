import Foundation
import Testing
import UIKit

@testable import Programs

@MainActor
@Suite("A program's link in the share sheet")
struct ProgramShareSheetTests {
    @Test("the program's name is on it before the page has loaded")
    func metadata() throws {
        let url = try #require(URL(string: "https://mcp.gettopset.app/p/7K3M9Q2X5V"))
        let item = ProgramLinkItem(url: url, name: "Strength and Size")
        let sheet = UIActivityViewController(activityItems: [item], applicationActivities: nil)
        #expect(item.activityViewControllerLinkMetadata(sheet)?.title == "Train Strength and Size with me")
        #expect(item.activityViewController(sheet, itemForActivityType: nil) as? URL == url)
    }
}
