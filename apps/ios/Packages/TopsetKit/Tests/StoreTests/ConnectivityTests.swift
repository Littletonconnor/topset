import Testing

@testable import Store

@MainActor
@Suite("Connectivity")
struct ConnectivityTests {
    @Test("coming back online is told once, and going offline or staying on isn't")
    func returns() {
        let connectivity = Connectivity.shared
        let wasOffline = connectivity.isOffline
        var returns = 0
        connectivity.update(offline: false)
        connectivity.onReturn = { returns += 1 }
        connectivity.update(offline: false)
        connectivity.update(offline: true)
        #expect(connectivity.isOffline && returns == 0)
        connectivity.update(offline: false)
        #expect(!connectivity.isOffline && returns == 1)
        connectivity.onReturn = nil
        connectivity.update(offline: wasOffline)
    }
}
