import Store
import Testing

@testable import History

@MainActor
@Suite("A friend's lift with nothing to draw")
struct FriendLiftMissingTests {
    private func words(_ outcome: FriendLiftsRead) -> (problem: String?, detail: String) {
        FriendLiftMissing.words(outcome, name: "Justin", lift: "Back Squat")
    }

    @Test("says what is true in each state")
    func states() {
        #expect(words(.reading).problem == nil)
        #expect(words(.reading).detail == "Getting Justin’s workouts…")
        #expect(words(.done).problem == nil)
        #expect(words(.done).detail == "Justin has no recent Back Squat workouts to show.")
        #expect(words(.offline).problem == "You’re offline")
        #expect(words(.needsAccount).problem == "Sign in again")
        #expect(words(.failed).problem == "Justin’s workouts didn’t load")
    }

    @Test("only no connection says offline", arguments: [FriendLiftsRead.reading, .done, .needsAccount, .failed])
    func neverOffline(outcome: FriendLiftsRead) {
        let said = words(outcome)
        #expect(!"\(said.problem ?? "") \(said.detail)".contains("line"))
    }

    @Test("Try again shows only where it can help")
    func retry() {
        #expect(FriendLiftMissing.canRetry(.offline))
        #expect(FriendLiftMissing.canRetry(.failed))
        #expect(!FriendLiftMissing.canRetry(.needsAccount))
        #expect(!FriendLiftMissing.canRetry(.reading))
    }
}
