import Testing
import UIKit

@testable import AppFeature

@Suite("AppTab")
struct AppTabTests {
    @Test("labelled tabs, in the order the design shows them")
    func order() {
        #expect(AppTab.allCases.map(\.title) == ["Today", "Programs", "History", "Friends", "You"])
    }

    @Test("every tab names an SF Symbol in outline, so the tab bar can fill the selected one")
    func symbols() {
        for tab in AppTab.allCases {
            #expect(UIImage(systemName: tab.symbol) != nil, "\(tab.symbol) is not an SF Symbol")
            #expect(!tab.symbol.hasSuffix(".fill"))
        }
    }
}
