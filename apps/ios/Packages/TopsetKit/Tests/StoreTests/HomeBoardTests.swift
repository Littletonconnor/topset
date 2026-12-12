import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Home board")
struct HomeBoardTests {
    @Test("a lifter's edit saves the layout, marks Home edited and queues one upload")
    func savesLayout() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let board = HomeBoard(context: container.mainContext)
        let week = HomeItemRecord.widget(id: "w", size: .small, widget: .init(type: .week))
        board.save(items: [week], byLifter: false)
        #expect(board.layout()?.editedAt == nil)
        board.save(items: [week.resized(to: .medium)], byLifter: true)
        let layout = try #require(board.layout())
        #expect(layout.editedAt != nil)
        #expect(layout.items.first?.size == .medium)
        #expect(layout.cadences == HomeLayoutRecord.Cadence.defaults)
        let entries = try container.mainContext.fetch(FetchDescriptor<OutboxEntry>())
        #expect(entries.map(\.kind) == [.putHomeLayout])
    }

    @Test("cadences stay in Settings order")
    func cadences() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let board = HomeBoard(context: container.mainContext)
        board.set(.beforeTraining, on: true)
        board.set(.endOfBlock, on: false)
        #expect(board.layout()?.cadences == [.beforeTraining, .weekly])
    }

    @Test("dismissing takes an insight off Home at once and queues the event")
    func dismisses() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let board = HomeBoard(context: container.mainContext)
        let insight = try Self.insight()
        container.mainContext.insert(insight)
        #expect(insight.isStacked(at: .now))
        board.dismiss(insight)
        #expect(!insight.isStacked(at: .now))
        let events = try container.mainContext.fetch(FetchDescriptor<HomeInsightEvent>())
        #expect(events.map(\.record?.kind) == [.dismissed])
        #expect(try container.mainContext.fetch(FetchDescriptor<OutboxEntry>()).map(\.kind) == [.postInsightEvent])
    }

    @Test("Not now hides an insight until tomorrow on this phone only")
    func notNow() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let board = HomeBoard(context: container.mainContext)
        let insight = try Self.insight()
        container.mainContext.insert(insight)
        let now = Date(timeIntervalSince1970: 1_797_271_200)
        board.notNow(insight, at: now)
        #expect(!insight.isStacked(at: now))
        #expect(insight.isStacked(at: now.addingTimeInterval(2 * 86_400)))
        #expect(insight.status == .active)
    }

    static func insight() throws -> HomeInsight {
        let json = """
            {"id":"ins_01JF0A6N8Q4Y3V2W1X0Z9B8C7D","connection_id":"con_01JF0A6N8Q4Y3V2W1X0Z9B8C7D",
            "author":"Claude","template":"trend","kind":"your_numbers","topic":{"kind":"exercise","id":"back-squat"},
            "lifecycle":{"kind":"persistent"},"headline":"Squat is up 18 lb in 7 weeks","body":null,"figures":[],
            "action":null,"question":null,"status":"active","pinned":false,
            "created_at":"2026-12-14T18:00:00Z","updated_at":"2026-12-14T18:00:00Z"}
            """
        return HomeInsight(try WireFormat.decoder().decode(InsightRecord.self, from: Data(json.utf8)))
    }
}
