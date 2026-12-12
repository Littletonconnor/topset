import Foundation
import Testing

@testable import Activities

struct DeepLinkTests {
    @Test func roundTripsThroughItsURL() throws {
        for link in [
            DeepLink.workout, .exercise("barbell-bench-press"), .proposal("pro_01JBX0A7Q4M2W7D1B5R6K3N0PZ"), .reports,
        ] {
            let url = try #require(link.url)
            #expect(DeepLink(url: url) == link)
        }
    }

    @Test func refusesOtherURLs() throws {
        let urls = ["https://gettopset.app/workout", "topset://settings", "topset://exercise", "topset://exercise/"]
        for text in urls {
            let url = try #require(URL(string: text))
            #expect(DeepLink(url: url) == nil, "\(text)")
        }
    }
}
