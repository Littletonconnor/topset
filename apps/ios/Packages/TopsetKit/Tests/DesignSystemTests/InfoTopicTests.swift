import Testing

@testable import DesignSystem

@Suite("Info topics")
struct InfoTopicTests {
    @Test("every topic answers first, in 120 words or fewer without its sources", arguments: InfoTopic.allCases)
    func wordLimit(topic: InfoTopic) {
        let text = ([topic.answer.text] + topic.parts.map(\.body)).joined(separator: " ")
        let words = text.split(whereSeparator: \.isWhitespace).count
        #expect(words <= 120)
        #expect(!topic.answer.bold.isEmpty)
        #expect(topic.parts.count <= 3)
    }

    @Test("every source opens a web page", arguments: InfoTopic.allCases)
    func sources(topic: InfoTopic) {
        for source in topic.sources {
            #expect(source.url?.scheme == "https")
        }
    }

    @Test("sets per muscle names the same span as the bands")
    func weeklySetsSpan() {
        #expect(InfoTopic.weeklySets.answer.bold == "6 to 16 hard sets")
    }
}
