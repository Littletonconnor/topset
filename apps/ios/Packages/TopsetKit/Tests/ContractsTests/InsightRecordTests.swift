import Foundation
import Testing

@testable import Contracts

@Suite("Insight record")
struct InsightRecordTests {
    @Test("reads the schema's insights, a finding and a question", arguments: ["example", "question"])
    func readsFixture(_ name: String) throws {
        let url = HomeLayoutRecordTests.schemaFixtures.appending(path: "Insight/\(name).json")
        let insight = try WireFormat.decoder().decode(InsightRecord.self, from: try Data(contentsOf: url))
        #expect(!insight.headline.isEmpty)
        if name == "question" {
            #expect(insight.kind == .ask)
            #expect(insight.action == nil)
            #expect((insight.question?.answers.count ?? 0) >= 2)
        } else {
            #expect(insight.figures.first?.display.isEmpty == false)
        }
    }

    @Test("an event sends a missing answer as null")
    func eventKeys() throws {
        let event = InsightEventRecord(
            id: "dis-1", kind: .notNow, answer: nil, at: Date(timeIntervalSince1970: 1_797_271_200))
        let json = String(decoding: try WireFormat.encoder().encode(event), as: UTF8.self)
        #expect(json.contains(#""answer":null"#))
        #expect(json.contains(#""kind":"not_now""#))
    }
}
