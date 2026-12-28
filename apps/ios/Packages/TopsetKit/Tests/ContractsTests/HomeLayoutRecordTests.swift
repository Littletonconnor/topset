import Foundation
import Testing

@testable import Contracts

@Suite("Home layout record")
struct HomeLayoutRecordTests {
    static let schemaFixtures = URL(filePath: #filePath).resolvingSymlinksInPath()
        .deletingLastPathComponent()  // ContractsTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // TopsetKit
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()  // ios
        .deletingLastPathComponent()  // apps
        .deletingLastPathComponent()  // repository root
        .appending(path: "packages/schema/fixtures/valid")

    @Test("an older layout reads as cards: a stack is one card a chart, and what Topset no longer draws is left out")
    func readsFixture() throws {
        let data = try Data(contentsOf: Self.schemaFixtures.appending(path: "HomeLayout/established.json"))
        let layout = try WireFormat.decoder().decode(HomeLayoutRecord.self, from: data)
        let finding = try #require(InsightID(rawValue: "ins_01JF0A6N8Q4Y3V2W1X0Z9B8C7D"))
        #expect(layout.items == [.widget(id: "0-s1", type: .recovery), .insight(id: "p1", insightID: finding)])
        #expect(layout.cadences == [.weekly, .endOfBlock])
        #expect(layout.editedAt != nil)
    }

    @Test("a chart two stacks hold gets one card, and its id still fits")
    func oncePerChart() throws {
        let chart = #"{"type":"%","exercise_id":null,"goal_id":null}"#
        func stack(_ id: String, _ types: [String]) -> String {
            let charts = types.map { chart.replacingOccurrences(of: "%", with: $0) }.joined(separator: ",")
            return #"{"kind":"stack","id":"\#(id)","size":"large","widgets":[\#(charts)]}"#
        }
        let long = String(repeating: "s", count: 40)
        let json = "[\(stack(long, ["goal", "volume"])),\(stack("b", ["volume", "records"]))]"
        let items = try WireFormat.decoder().decode(HomeItemList.self, from: Data(json.utf8)).items
        #expect(items.map(\.id) == ["0-" + long.prefix(38), "1-" + long.prefix(38), "1-b"])
        #expect(Set(items.map(\.id)).count == 3)
    }

    @Test("sends an untouched Home with explicit nulls and a size, and reads it back the same")
    func roundTrip() throws {
        let layout = HomeLayoutRecord(
            items: [.widget(id: "w1", type: .records), .widget(id: "w2", type: .goal)], editedAt: nil,
            cadences: HomeLayoutRecord.Cadence.defaults)
        let json = String(decoding: try WireFormat.encoder().encode(layout), as: UTF8.self)
        #expect(json.contains(#""edited_at":null"#))
        #expect(json.contains(#""goal_id":null"#))
        #expect(json.contains(#""exercise_id":null"#))
        #expect(json.contains(#""size":"medium""#))
        #expect(try WireFormat.decoder().decode(HomeLayoutRecord.self, from: Data(json.utf8)) == layout)
    }
}
