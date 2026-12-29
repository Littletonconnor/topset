import Foundation
import Testing

@testable import Activities

struct DeepLinkTests {
    @Test func roundTripsThroughItsURL() throws {
        for link in [
            DeepLink.workout, .run, .exercise("barbell-bench-press"), .proposal("pro_01JBX0A7Q4M2W7D1B5R6K3N0PZ"),
            .reports,
            .friend("7K3M9Q2X5V"), .sharedProgram("7K3M9Q2X5V"), .sharedWorkout("7K3M9Q2X5V"),
            .challengeResult("chl_01JBX0A7Q4M2W7D1B5R6K3N0PZ:week:2026-12-14"),
        ] {
            let url = try #require(link.url)
            #expect(DeepLink(url: url) == link)
        }
    }

    @Test func readsTheAppLinksAChatHandsOut() throws {
        let open = "https://mcp.gettopset.app/open"
        let proposal = try #require(URL(string: "\(open)/proposals/prp_01M9M8WRD0095EP8N987ANRJAA"))
        #expect(DeepLink(url: proposal) == .proposal("prp_01M9M8WRD0095EP8N987ANRJAA"))
        let report = try #require(URL(string: "\(open)/reports/rpt_01JEBA7K3M9Q2X5V8C4N6R1T0H"))
        #expect(DeepLink(url: report) == .reports)
    }

    @Test func readsAFriendLink() throws {
        let link = try #require(URL(string: "https://mcp.gettopset.app/f/7K3M9Q2X5V"))
        #expect(DeepLink(url: link) == .friend("7K3M9Q2X5V"))
        let button = try #require(URL(string: "topset://friends/7K3M9Q2X5V"))
        #expect(DeepLink(url: button) == .friend("7K3M9Q2X5V"))
    }

    @Test func readsAProgramLink() throws {
        let link = try #require(URL(string: "https://mcp.gettopset.app/p/7K3M9Q2X5V"))
        #expect(DeepLink(url: link) == .sharedProgram("7K3M9Q2X5V"))
        let button = try #require(URL(string: "topset://p/7K3M9Q2X5V"))
        #expect(DeepLink(url: button) == .sharedProgram("7K3M9Q2X5V"))
    }

    @Test func readsAWorkoutLink() throws {
        let link = try #require(URL(string: "https://mcp.gettopset.app/w/7K3M9Q2X5V"))
        #expect(DeepLink(url: link) == .sharedWorkout("7K3M9Q2X5V"))
    }

    @Test func refusesOtherURLs() throws {
        let urls = [
            "https://gettopset.app/workout", "https://mcp.gettopset.app/v1", "https://example.com/open/reports",
            "https://mcp.gettopset.app/open/proposals", "topset://settings", "topset://exercise", "topset://exercise/",
            "https://mcp.gettopset.app/f/", "topset://friends",
            "https://mcp.gettopset.app/p/", "topset://p",
            "https://mcp.gettopset.app/w/", "topset://w", "https://mcp.gettopset.app/x/7K3M9Q2X5V",
        ]
        for text in urls {
            let url = try #require(URL(string: text))
            #expect(DeepLink(url: url) == nil, "\(text)")
        }
    }
}
