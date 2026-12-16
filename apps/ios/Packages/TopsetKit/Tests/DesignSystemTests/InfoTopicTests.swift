import Foundation
import Testing

@testable import DesignSystem

@Suite("Info topics")
struct InfoTopicTests {
    @Test("every sheet reads in under 120 words before its sources", arguments: InfoTopic.allCases)
    func short(topic: InfoTopic) {
        #expect(topic.wordCount <= 120)
    }

    @Test("every sheet leads with an answer and holds at most three sections", arguments: InfoTopic.allCases)
    func shape(topic: InfoTopic) {
        #expect(!topic.answer.isEmpty)
        #expect(!topic.sections.isEmpty)
        #expect(topic.sections.count <= 3)
    }

    @Test("a section is at most two sentences", arguments: InfoTopic.allCases)
    func sections(topic: InfoTopic) {
        for section in topic.sections {
            let sentences = section.text.split(whereSeparator: { ".?".contains($0) }).filter {
                !$0.trimmingCharacters(in: .whitespaces).isEmpty
            }
            #expect(sentences.count <= 2, "\(section.label)")
        }
    }

    @Test("only the three ideas a label cannot carry get a sheet")
    func few() {
        #expect(InfoTopic.allCases.count <= 3)
    }

    @Test("each topic is explained once")
    func unique() {
        let titles = InfoTopic.allCases.map(\.title)
        #expect(Set(titles).count == titles.count)
    }

    @Test("every source opens a web page", arguments: InfoTopic.allCases)
    func sources(topic: InfoTopic) {
        for source in topic.sources {
            #expect(source.url?.scheme == "https", "\(source.authors)")
        }
    }
}
