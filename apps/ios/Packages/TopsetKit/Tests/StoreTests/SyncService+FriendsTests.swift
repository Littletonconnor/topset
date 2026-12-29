import APIClient
import Testing

@testable import Store

@MainActor
@Suite("Friends requests")
struct SyncServiceFriendsTests {
    @Test("only a phone that never reached the server is offline")
    func offline() {
        #expect(SyncService.isOffline(APIError.unavailable(status: nil)))
        #expect(SyncService.isOffline(AuthError.offline))
        #expect(!SyncService.isOffline(APIError.unavailable(status: 503)))
        #expect(!SyncService.isOffline(APIError.notHTTP))
        #expect(!SyncService.isOffline(APIError.unauthorized))
    }

    @Test("with no account, a friend's lifts ask for a sign-in and never say offline")
    func signedOut() async throws {
        let sync = SyncService(container: try TopsetStore.makeContainer(inMemory: true))
        #expect(await sync.refreshFriendLifts("back-squat", friendID: "ath_sam") == .needsAccount)
    }
}
