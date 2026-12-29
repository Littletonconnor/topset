import Foundation
import Store
import Testing

@testable import Programs

@Suite("Ask your AI steps")
struct AskTopicStepsTests {
    private func day(_ date: Date) -> AskTopic {
        .day(date: date, dayKey: "lower", programID: "prg_1", dayName: "Lower")
    }

    @Test("two things to do with an AI connected, and connecting one comes first without")
    func order() {
        let topic = day(.now)
        #expect(topic.steps(.claude).map(\.title) == ["Say what's going on", "Review it here"])
        #expect(topic.steps(nil).map(\.title) == ["Connect your AI", "Say what's going on", "Review it here"])
    }

    @Test("the first step says how the prompt gets into each app, and what to add")
    func how() {
        let topic = day(.now)
        #expect(
            topic.steps(.claude)[0].detail == "The prompt is already typed. Add your own words, then send.")
        #expect(topic.steps(.gemini)[0].detail.hasPrefix("Paste the prompt in Gemini."))
        #expect(topic.steps(.cursor)[0].detail.hasPrefix("Paste the prompt in Grok on your computer."))
        #expect(AskTopic.coachProgram.steps(.claude)[0].detail.contains("a photo of it"))
    }

    @Test("a change to today says today, and to another day names it")
    func dayNames() throws {
        #expect(day(.now).title == "Change today's workout")
        #expect(day(.now).arrives.detail == "Only today changes, once you accept.")
        let later = try #require(Calendar.current.date(byAdding: .day, value: 2, to: .now))
        let name = later.formatted(.dateTime.weekday(.wide))
        #expect(day(later).title == "Change \(name)'s workout")
        #expect(day(later).arrives.detail == "Only \(name) changes, once you accept.")
    }
}
