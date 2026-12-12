import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Feedback sender")
struct FeedbackSenderTests {
    @Test("a message is saved and queued for the server in one save")
    func queues() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let sender = FeedbackSender(context: container.mainContext, appVersion: "1.0 (42)", device: "Test")
        let message = try #require(
            sender.send("  The rest timer kept running.\n", screen: "settings"))
        #expect(message.body == "The rest timer kept running.")
        #expect(message.record?.id.rawValue == message.id)
        let entries = try container.mainContext.fetch(FetchDescriptor<OutboxEntry>())
        #expect(entries.map(\.kind) == [.putFeedback])
        #expect(entries.first?.recordID == message.id)
    }

    @Test("two messages are two entries, never one overwriting the other")
    func separate() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let sender = FeedbackSender(context: container.mainContext, appVersion: "1.0 (42)", device: "Test")
        sender.send("One", screen: nil)
        sender.send("Two", screen: nil)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<FeedbackMessage>()) == 2)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<OutboxEntry>()) == 2)
    }

    @Test("blank or too long saves nothing")
    func refuses() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let sender = FeedbackSender(context: container.mainContext, appVersion: "1.0 (42)", device: "Test")
        #expect(sender.send(" \n ", screen: nil) == nil)
        #expect(
            sender.send(String(repeating: "a", count: 2001), screen: nil) == nil)
        #expect(FeedbackSender.canSend(String(repeating: "a", count: 2000)))
        #expect(try container.mainContext.fetchCount(FetchDescriptor<FeedbackMessage>()) == 0)
    }

    @Test("the device names the model and iOS version, nothing about the lifter")
    func device() {
        #expect(FeedbackSender.device.contains(" · iOS "))
    }
}
