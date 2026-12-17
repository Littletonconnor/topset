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
        if case .widget(_, _, let strength) = layout.items[1] {
            #expect(strength.exerciseIDs == ["back-squat", "deadlift"])
        } else {
            Issue.record("expected the Strength widget second")
        }
    }

    @Test("Strength's chosen lifts go out in their order; none chosen sends no key, and reads back empty")
    func strengthLifts() throws {
        let chosen = BuiltInWidget(type: .strength, exerciseIDs: ["deadlift", "back-squat"])
        let json = String(decoding: try WireFormat.encoder().encode(chosen), as: UTF8.self)
        #expect(json.contains(#""exercise_ids":["deadlift","back-squat"]"#))
        #expect(try WireFormat.decoder().decode(BuiltInWidget.self, from: Data(json.utf8)) == chosen)
        let untouched = String(decoding: try WireFormat.encoder().encode(BuiltInWidget(type: .week)), as: UTF8.self)
        #expect(!untouched.contains("exercise_ids"))
        let old = Data(#"{"type":"strength","exercise_id":"deadlift","goal_id":null}"#.utf8)
        #expect(try WireFormat.decoder().decode(BuiltInWidget.self, from: old).exerciseIDs.isEmpty)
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
