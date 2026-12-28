import Foundation
import Testing

@testable import Store

@Suite("Kept text")
struct KeptTextTests {
    @Test("says every kind of value the app saves, and reads it back as it was")
    func roundTrip() throws {
        let table: [String: Any] = [
            "bytes": Data([1, 2, 3]), "word": "gain", "yes": true, "whole": 12, "part": 0.25,
            "day": Date(timeIntervalSinceReferenceDate: 700_000_000.5), "names": ["a", "b"],
            "spans": [[1.5, 2.5]], "times": ["push-a": 2],
        ]
        for (name, value) in table {
            let text = try #require(KeptText.text(of: value), "\(name)")
            let back = try #require(KeptText.value(of: text), "\(name)")
            #expect(KeptText.text(of: back) == text, "\(name)")
        }
        let whole = try #require(KeptText.text(of: table))
        let back = try #require(KeptText.value(of: whole) as? [String: Any])
        #expect(back["bytes"] as? Data == Data([1, 2, 3]))
        #expect(back["day"] as? Date == Date(timeIntervalSinceReferenceDate: 700_000_000.5))
        #expect(back["spans"] as? [[Double]] == [[1.5, 2.5]])
        #expect(back["times"] as? [String: Int] == ["push-a": 2])
    }

    @Test("a table reads the same however it was built, so it isn't sent twice")
    func steady() {
        let names = (0..<40).map { "key-\($0)" }
        let one = Dictionary(uniqueKeysWithValues: names.map { ($0, 1) })
        let two = Dictionary(uniqueKeysWithValues: names.reversed().map { ($0, 1) })
        #expect(KeptText.text(of: one) == KeptText.text(of: two))
    }

    @Test("what it can't read is nothing")
    func unreadable() {
        #expect(KeptText.text(of: Double.nan) == nil)
        #expect(KeptText.value(of: #"{"other":1}"#) == nil)
    }
}
