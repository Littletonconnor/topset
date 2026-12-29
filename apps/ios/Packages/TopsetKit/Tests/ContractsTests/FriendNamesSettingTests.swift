import Foundation
import Observation
import Synchronization
import Testing

@testable import Contracts

@Suite("Friends' names on every screen")
struct FriendNamesSettingTests {
    @Test("a screen that wrote a name redraws when a second friend shares it")
    func redraws() {
        let setting = FriendNamesSetting()
        setting.names = FriendNames(["Riley Chen"])
        let redrawn = Mutex(false)
        let name = withObservationTracking {
            setting.names.short("Riley Chen")
        } onChange: {
            redrawn.withLock { $0 = true }
        }
        #expect(name == "Riley")
        setting.names = FriendNames(["Riley Chen", "Riley Park"])
        #expect(redrawn.withLock { $0 })
        #expect(setting.names.short("Riley Chen") == "Riley C.")
    }
}
