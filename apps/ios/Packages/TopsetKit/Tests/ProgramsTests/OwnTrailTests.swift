import DesignSystem
import Foundation
import Testing

@testable import Programs

@MainActor
@Suite("Your own trail")
struct OwnTrailTests {
    @Test("the pin goes as far as the minutes do, and stops beside the flag")
    func along() {
        #expect(OwnTrail(minutes: 45, target: 90).along == 45)
        #expect(OwnTrail(minutes: 90, target: 90).along < 90)
        #expect(OwnTrail(minutes: 200, target: 90).along == OwnTrail(minutes: 90, target: 90).along)
    }

    @Test("a week that made it is at dusk, whatever the hour")
    func dusk() throws {
        let noon = try #require(Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: .now))
        #expect(OwnTrail(minutes: 20, target: 90).light(at: noon) == .day)
        #expect(OwnTrail(minutes: 90, target: 90).light(at: noon) == .dusk)
    }
}
