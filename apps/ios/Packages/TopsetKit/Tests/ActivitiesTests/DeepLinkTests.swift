import Foundation
import Testing

@testable import Activities

struct DeepLinkTests {
    @Test func roundTripsThroughItsURL() throws {
        for link in [DeepLink.workout, .exercise("barbell-bench-press")] {
            let url = try #require(link.url)
            #expect(DeepLink(url: url) == link)
        }
    }

    @Test func refusesOtherURLs() throws {
        let urls = ["https://topset.app/workout", "topset://settings", "topset://exercise", "topset://exercise/"]
        for text in urls {
            let url = try #require(URL(string: text))
            #expect(DeepLink(url: url) == nil, "\(text)")
        }
    }
}
