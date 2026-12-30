import Foundation
import Store
import SwiftData
import Testing

@testable import Settings

@MainActor
@Suite("Sync screen")
struct SyncScreenTests {
    private func item(_ state: SyncItem.State, kind: String? = "Workout") -> SyncItem {
        SyncItem(id: UUID().uuidString, title: "Push day", kind: kind, changedAt: .now, state: state)
    }

    @Test("nothing waiting is one calm line")
    func synced() {
        let summary = SyncScreen.summary(status: .upToDate, items: [], syncedAt: nil)
        #expect(summary.title == "Everything is synced")
        #expect(summary.message == "Your training is backed up to your Topset account.")
    }

    @Test("waiting changes count in the right plural")
    func sending() {
        #expect(
            SyncScreen.summary(status: .pending(1), items: [item(.sending)], syncedAt: nil).title == "Sending 1 change")
        let two = SyncScreen.summary(status: .pending(2), items: [item(.sending), item(.retrying)], syncedAt: nil)
        #expect(two.title == "Sending 2 changes")
    }

    @Test("offline is calm and a refusal says what happens next")
    func trouble() {
        let offline = SyncScreen.summary(status: .pending(2), items: [item(.offline), item(.sending)], syncedAt: nil)
        #expect(offline.title == "Saved on this phone")
        #expect(offline.message == "2 changes send when you’re back online.")
        let refused = SyncScreen.summary(status: .pending(2), items: [item(.refused), item(.offline)], syncedAt: nil)
        #expect(refused.title == "1 change didn’t go through")
    }

    @Test("a row says what the change is and how it is going")
    func rows() {
        #expect(SyncScreen.detail(for: item(.refused)) == "Workout · didn’t go through")
        #expect(SyncScreen.detail(for: item(.sending, kind: nil)).hasPrefix("Changed "))
        #expect(SyncScreen.value(for: .offline) == "Waiting")
        #expect(SyncScreen.value(for: .refused) == nil)
    }

    @Test("a change from an earlier day says which day")
    func earlierDay() throws {
        let now = try #require(LocalDate.date(from: "2026-12-30")).addingTimeInterval(20 * 3600)
        let change = SyncItem(
            id: "a", title: "Push day", kind: "Workout", changedAt: now.addingTimeInterval(-2 * 86_400), state: .sending
        )
        let day = change.changedAt.formatted(.dateTime.month(.abbreviated).day())
        #expect(SyncScreen.detail(for: change, now: now).contains(day))
        #expect(!SyncScreen.detail(for: change, now: change.changedAt).contains(day))
        func message(_ now: Date) -> String {
            SyncScreen.summary(status: .upToDate, items: [], syncedAt: change.changedAt, now: now).message
        }
        #expect(message(now).contains(day))
        #expect(!message(change.changedAt).contains(day))
    }

    @Test("no change is called sending before a sign-in")
    func signedOut() {
        #expect(SyncScreen.canSend(.pending(1)))
        #expect(!SyncScreen.canSend(.waitingForAccount))
        #expect(!SyncScreen.canSend(.needsSignIn))
    }

    @Test("the list refreshes when a change is added, edited again or tried again")
    func signature() {
        let entry = OutboxEntry(kind: .putSettings, recordID: "set_1")
        let first = SyncScreen.signature([entry])
        entry.attempts += 1
        let retried = SyncScreen.signature([entry])
        #expect(retried != first)
        entry.revision += 1
        #expect(SyncScreen.signature([entry]) != retried)
        #expect(SyncScreen.signature([]) != first)
        let other = OutboxEntry(kind: .putProfile, recordID: "ath_1")
        #expect(
            SyncScreen.signature([other]) != SyncScreen.signature([OutboxEntry(kind: .putSettings, recordID: "set_1")]))
        let failed = SyncScreen.signature([other])
        other.lastError = OutboxEntry.Failure.offline.rawValue
        #expect(SyncScreen.signature([other]) != failed)
    }
}
