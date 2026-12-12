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

    @Test("reads the schema's layout with every kind of item")
    func readsFixture() throws {
        let data = try Data(contentsOf: Self.schemaFixtures.appending(path: "HomeLayout/established.json"))
        let layout = try WireFormat.decoder().decode(HomeLayoutRecord.self, from: data)
        #expect(layout.items.map(\.id) == ["ai", "w1", "w2", "s1", "p1"])
        #expect(layout.items.first == .aiStack(id: "ai", size: .medium))
        #expect(layout.cadences == [.weekly, .endOfBlock])
        #expect(layout.editedAt != nil)
    }

    @Test("sends an untouched Home with explicit nulls, and reads it back the same")
    func roundTrip() throws {
        let layout = HomeLayoutRecord(
            items: [
                .widget(id: "w1", size: .small, widget: BuiltInWidget(type: .week)),
                .stack(
                    id: "s1", size: .small,
                    widgets: [BuiltInWidget(type: .calendar), BuiltInWidget(type: .strength, exerciseID: "deadlift")]),
            ],
            editedAt: nil, cadences: HomeLayoutRecord.Cadence.defaults)
        let json = String(decoding: try WireFormat.encoder().encode(layout), as: UTF8.self)
        #expect(json.contains(#""edited_at":null"#))
        #expect(json.contains(#""goal_id":null"#))
        #expect(json.contains(#""kind":"stack""#))
        #expect(try WireFormat.decoder().decode(HomeLayoutRecord.self, from: Data(json.utf8)) == layout)
    }

    @Test("an AI stack never shrinks to small")
    func aiStackSize() {
        #expect(HomeItemRecord.aiStack(id: "ai", size: .large).resized(to: .small).size == .medium)
        #expect(
            HomeItemRecord.widget(id: "w", size: .small, widget: .init(type: .week)).resized(to: .large).size == .large)
    }
}
