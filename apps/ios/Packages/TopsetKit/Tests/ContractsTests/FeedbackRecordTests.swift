import Foundation
import Testing

@testable import Contracts

@Suite("Feedback record")
struct FeedbackRecordTests {
    @Test("travels with the contract's keys, and a missing screen as null")
    func keys() throws {
        let id = try #require(FeedbackID(rawValue: "fbk_01JF0A6N8Q4Y3V2W1X0Z9B8C7D"))
        let record = FeedbackRecord(
            id: id, body: "Rest timer kept running.", appVersion: "1.0 (42)", device: "iPhone17,1 · iOS 26.2",
            screen: nil, sentAt: Date(timeIntervalSince1970: 1_797_271_200))
        let json = String(decoding: try WireFormat.encoder().encode(record), as: UTF8.self)
        #expect(json.contains(#""app_version":"1.0 (42)""#))
        #expect(json.contains(#""screen":null"#))
        #expect(json.contains(#""sent_at":"2026-12-14T18:00:00Z""#))
        let read = try WireFormat.decoder().decode(FeedbackRecord.self, from: Data(json.utf8))
        #expect(read == record)
    }
}
