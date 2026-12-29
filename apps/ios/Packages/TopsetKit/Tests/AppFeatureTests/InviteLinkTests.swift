import Activities
import Foundation
import Testing

@testable import AppFeature

@MainActor
@Suite("A friend's link kept while signing up")
struct InviteLinkTests {
    let defaults = UserDefaults(suiteName: "invite-\(UUID().uuidString)") ?? .standard

    @Test(
        "a friend's link opens once after sign-up",
        arguments: [
            ("https://mcp.gettopset.app/f/K7M2QX", DeepLink.friend("K7M2QX")),
            ("topset://friends/K7M2QX", .friend("K7M2QX")),
            ("https://mcp.gettopset.app/p/K7M2QX", .sharedProgram("K7M2QX")),
            ("https://mcp.gettopset.app/w/K7M2QX", .sharedWorkout("K7M2QX")),
            ("topset://w/K7M2QX", .sharedWorkout("K7M2QX")),
        ])
    func keeps(address: String, link: DeepLink) throws {
        InviteLink.keep(try #require(URL(string: address)), in: defaults)
        #expect(InviteLink.take(from: defaults) == link)
        #expect(InviteLink.take(from: defaults) == nil)
    }

    @Test("a link that needs training on the phone is not kept, and leaves a friend's in place")
    func ignores() throws {
        InviteLink.keep(try #require(URL(string: "topset://friends/K7M2QX")), in: defaults)
        InviteLink.keep(try #require(URL(string: "topset://workout")), in: defaults)
        #expect(InviteLink.take(from: defaults) == .friend("K7M2QX"))
    }

    @Test("a pasted link is kept, alone or inside the message it came in")
    func pasted() {
        #expect(InviteLink.keep(pasted: "https://mcp.gettopset.app/f/K7M2QX\n", in: defaults))
        #expect(InviteLink.take(from: defaults) == .friend("K7M2QX"))
        #expect(InviteLink.keep(pasted: "Train with me: https://mcp.gettopset.app/w/K7M2QX", in: defaults))
        #expect(InviteLink.take(from: defaults) == .sharedWorkout("K7M2QX"))
    }

    @Test("anything else pasted is not an invite", arguments: ["", "bench 225", "https://example.com/f/K7M2QX"])
    func pastedElse(text: String) {
        #expect(!InviteLink.keep(pasted: text, in: defaults))
        #expect(InviteLink.take(from: defaults) == nil)
    }
}
