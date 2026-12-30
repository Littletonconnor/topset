import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Sync before signing out")
struct SyncServiceSignOutTests {
    @Test("with no account, every change counts as only on this phone")
    func noAccount() async throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        log.add(try #require(Catalog.exercise("barbell-bench-press")), to: log.start(), for: nil)
        try container.mainContext.save()
        let sync = SyncService(container: container)
        let check = await sync.checkBeforeSignOut()
        #expect(check == SyncService.SignOutCheck(unsent: 1, hasAccount: false))
    }

    @Test("an empty outbox has nothing to lose")
    func nothingWaiting() async throws {
        let sync = SyncService(container: try TopsetStore.makeContainer(inMemory: true))
        #expect(await sync.checkBeforeSignOut().unsent == 0)
    }

    @Test("stopping forgets the account and when it last synced")
    func stop() async throws {
        let sync = SyncService(container: try TopsetStore.makeContainer(inMemory: true))
        await sync.stop()
        #expect(sync.configuration == nil)
        #expect(sync.status == .waitingForAccount)
        #expect(sync.syncedAt == nil)
        #expect(sync.trouble == nil)
    }

    @Test("a set logged while the question is open is noticed")
    func loggedMeanwhile() async throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let sync = SyncService(container: container)
        #expect(await sync.checkBeforeSignOut().unsent == 0)
        #expect(await !sync.hasMoreToSend())
        let log = WorkoutLog(context: container.mainContext)
        log.add(try #require(Catalog.exercise("barbell-bench-press")), to: log.start(), for: nil)
        #expect(await sync.hasMoreToSend())
        #expect(await sync.checkBeforeSignOut().unsent == 1)
        #expect(await !sync.hasMoreToSend())
    }
}
