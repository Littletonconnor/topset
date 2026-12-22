import Foundation
import Testing

@testable import Store

@Suite("Spoken mile times")
struct RunVoiceTests {
    @Test("on until the lifter turns it off")
    func defaultsOn() throws {
        let defaults = try #require(UserDefaults(suiteName: "RunVoiceTests.\(UUID().uuidString)"))
        #expect(RunVoice.isOn(defaults))
        defaults.set(false, forKey: RunVoice.key)
        #expect(!RunVoice.isOn(defaults))
    }
}
