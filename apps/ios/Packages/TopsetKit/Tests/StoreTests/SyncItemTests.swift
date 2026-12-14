import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Sync item")
struct SyncItemTests {
    @Test("a waiting workout reads by its name")
    func workout() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        _ = WorkoutLog(context: context).start(name: "Push day")
        let entries = try context.fetch(FetchDescriptor<OutboxEntry>())
        let items = SyncItem.items(entries, in: context)
        #expect(items.map(\.title) == ["Push day"])
        #expect(items.first?.kind == "Workout")
        #expect(items.first?.state == .sending)
    }

    @Test("the last failure sets the state")
    func states() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let entry = OutboxEntry(kind: .putSettings, recordID: "set_1")
        context.insert(entry)
        entry.lastError = OutboxEntry.Failure.refused.rawValue
        #expect(SyncItem.item(for: entry, in: context).state == .refused)
        #expect(SyncItem.item(for: entry, in: context).title == "Settings")
        entry.lastError = OutboxEntry.Failure.offline.rawValue
        #expect(SyncItem.item(for: entry, in: context).state == .offline)
        entry.lastError = "an error text from an older build"
        #expect(SyncItem.item(for: entry, in: context).state == .sending)
    }
}
