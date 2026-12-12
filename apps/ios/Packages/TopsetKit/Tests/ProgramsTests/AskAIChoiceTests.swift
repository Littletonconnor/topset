import Foundation
import Store
import Testing

@testable import Programs

@Suite("Ask your AI choice")
struct AskAIChoiceTests {
    private let now = Date(timeIntervalSince1970: 1_797_000_000)

    @Test("with nothing connected there is nothing to ask")
    func none() {
        let choice = AskAIChoice(connections: [], remembered: "claude")
        #expect(choice.entries.isEmpty)
        #expect(choice.selected == nil)
        #expect(choice.names == nil)
    }

    @Test("one connection is the one asked, by name")
    func one() {
        let choice = AskAIChoice(connections: [AIConnection(client: .chatgpt)], remembered: nil)
        #expect(choice.selected == .chatgpt)
        #expect(choice.names == "ChatGPT")
    }

    @Test("the most recently used app comes first and is asked by default")
    func recent() {
        let claude = AIConnection(client: .claude, at: now.addingTimeInterval(-86_400 * 10))
        claude.lastUsedAt = now.addingTimeInterval(-86_400 * 3)
        let chatgpt = AIConnection(client: .chatgpt, at: now.addingTimeInterval(-86_400))
        chatgpt.lastUsedAt = now
        let gemini = AIConnection(client: .gemini, at: now.addingTimeInterval(-86_400 * 2))
        let choice = AskAIChoice(connections: [claude, gemini, chatgpt], remembered: nil)
        #expect(choice.entries.map(\.client) == [.chatgpt, .claude, .gemini])
        #expect(choice.selected == .chatgpt)
    }

    @Test("the lifter's last pick wins while it is still connected")
    func remembered() {
        let connections = [AIConnection(client: .claude), AIConnection(client: .chatgpt)]
        #expect(AskAIChoice(connections: connections, remembered: "chatgpt").selected == .chatgpt)
        #expect(AskAIChoice(connections: connections, remembered: "gemini").selected == .claude)
    }

    @Test("two connections to one app show once; disconnected ones not at all")
    func dedupe() {
        let gone = AIConnection(client: .gemini)
        gone.revokedAt = now
        let choice = AskAIChoice(
            connections: [AIConnection(client: .claude), AIConnection(client: .claude), gone], remembered: nil)
        #expect(choice.entries.map(\.client) == [.claude])
    }

    @Test("rows say when each app last used Topset, or when it was connected")
    func detail() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let used = AskAIChoice.Entry(client: .claude, lastUsedAt: now, connectedAt: now)
        #expect(AskAIChoice.detail(used, now: now, calendar: calendar) == "Last used today")
        let fresh = AskAIChoice.Entry(client: .gemini, lastUsedAt: nil, connectedAt: now.addingTimeInterval(-86_400))
        #expect(AskAIChoice.detail(fresh, now: now, calendar: calendar) == "Connected yesterday")
    }
}
