import Foundation
import Synchronization
import Testing

@testable import Contracts
@testable import Store

@Suite("RecordReader")
struct RecordReaderTests {
    /// Counts how often it is read from JSON.
    private struct Counted: Decodable, Sendable {
        static let reads = Mutex(0)
        let name: String

        enum CodingKeys: CodingKey { case name }

        init(from decoder: any Decoder) throws {
            Self.reads.withLock { $0 += 1 }
            name = try decoder.container(keyedBy: CodingKeys.self).decode(String.self, forKey: .name)
        }
    }

    private func json(_ name: String) -> Data { Data(#"{"name":"\#(name)"}"#.utf8) }

    @Test("a record is read once until it changes, and only the last few stay")
    func once() {
        for _ in 0..<5 { #expect(RecordReader.read(Counted.self, from: json("Sam"))?.name == "Sam") }
        #expect(Counted.reads.withLock { $0 } == 1)

        #expect(RecordReader.read(Counted.self, from: json("Alex"))?.name == "Alex")
        #expect(Counted.reads.withLock { $0 } == 2)

        for index in 0..<RecordReader.most { _ = RecordReader.read(Counted.self, from: json("\(index)")) }
        #expect(RecordReader.read(Counted.self, from: json("Sam"))?.name == "Sam")
        #expect(Counted.reads.withLock { $0 } == 3 + RecordReader.most)
    }

    @Test("the friends on the phone change as soon as what they are read from does")
    func changes() {
        let state = FriendsState(at: .now)
        #expect(state.tab.people.isEmpty)
        var tab = FriendsTabRecord.empty
        tab.people = [FriendRecord(athleteID: "ath_1", displayName: "Sam", me: false, friendsSince: nil, week: nil)]
        state.apply(tab, at: .now)
        #expect(state.tab.people.map(\.displayName) == ["Sam"])
        state.apply(.empty, at: .now)
        #expect(state.tab.people.isEmpty)
    }
}
