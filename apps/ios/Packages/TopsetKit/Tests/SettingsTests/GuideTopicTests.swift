import Foundation
import Store
import Testing
import Training

@testable import Settings

@MainActor
@Suite("The guide's topics in You")
struct GuideTopicTests {
    private let topics = GuideTopic.groups(effort: .rpe).flatMap(\.topics)

    @Test("every topic has an id of its own that opens its page")
    func ids() {
        #expect(Set(topics.map(\.id)).count == topics.count)
        for topic in topics {
            #expect(GuideTopic.find(topic.id, effort: .rpe)?.heading == topic.heading)
        }
        #expect(GuideTopic.find("gone", effort: .rpe) == nil)
    }

    @Test("every topic opens on a lift from the catalog")
    func lifts() {
        for topic in topics { #expect(Catalog.exercise(topic.lift) != nil, "\(topic.id)") }
    }

    @Test("every topic is short enough to read between sets")
    func length() {
        for topic in topics {
            #expect(String(localized: topic.text).split(separator: " ").count <= 40, "\(topic.id)")
        }
    }

    @Test("how to do a lift shows the lift's own cues")
    func cues() throws {
        let topic = try #require(topics.first { $0.id == "how-to" })
        guard case .rows(let rows) = topic.picture else {
            Issue.record("It has no rows")
            return
        }
        #expect(rows.count == 3)
    }

    @Test("a lifter in their first year reads reps left, never RPE")
    func repsLeft() {
        for topic in GuideTopic.groups(effort: .repsLeft).flatMap(\.topics) {
            #expect(!String(localized: topic.text).contains("RPE"), "\(topic.id)")
            #expect(!String(localized: topic.place).contains("RPE"), "\(topic.id)")
        }
    }

    @Test("a lifter who is never asked to rate a set has no topic on it")
    func neverRates() {
        let topics = GuideTopic.groups(effort: nil).flatMap(\.topics)
        #expect(!topics.contains { $0.id == "rate-set" })
        for topic in topics {
            #expect(!String(localized: topic.text).contains("RPE"), "\(topic.id)")
        }
        #expect(GuideTopic.find("rate-set", effort: nil) == nil)
    }

    @Test("VoiceOver hears the way there as words")
    func spoken() {
        #expect(GuideTopicScreen.spoken("You › Your data") == "You, then Your data")
        #expect(GuideTopicScreen.spoken("⋯ › Swap") == "the menu button, then Swap")
    }
}
