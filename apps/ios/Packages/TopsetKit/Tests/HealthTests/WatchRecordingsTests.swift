import Foundation
import Testing

@testable import Health

@Suite("Workouts the Watch saves to Health")
@MainActor
struct WatchRecordingsTests {
    private let now = Date(timeIntervalSince1970: 1_798_200_000)

    private func recordings() throws -> WatchRecordings {
        let name = "watch-recordings-\(UUID().uuidString)"
        return WatchRecordings(defaults: try #require(UserDefaults(suiteName: name)))
    }

    @Test("the phone waits half an hour after the end, then writes its own")
    func waits() throws {
        let watch = try recordings()
        #expect(!watch.holds("ses_1", endedAt: now, now: now))
        watch.add("ses_1")
        #expect(watch.holds("ses_1", endedAt: now, now: now.addingTimeInterval(60)))
        #expect(!watch.holds("ses_1", endedAt: now, now: now.addingTimeInterval(1801)))
        #expect(!watch.holds("ses_2", endedAt: now, now: now))
    }

    @Test("once the Watch has saved it there is nothing to wait for")
    func saved() throws {
        let watch = try recordings()
        watch.add("ses_1")
        watch.remove("ses_1")
        #expect(!watch.holds("ses_1", endedAt: now, now: now))
    }
}
