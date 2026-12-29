import DesignSystem
import Foundation
import Testing

@testable import Programs

@MainActor
@Suite("Your own trail")
struct OwnTrailTests {
    @Test("the pin goes as far as the minutes do, and stays short of the flag until the target is met")
    func short() {
        #expect(OwnTrail(minutes: 45, target: 90).along == 45)
        #expect(OwnTrail(minutes: 89, target: 90).along < 90)
    }

    @Test("a week that made it is past the flag, and further past the more it does", arguments: [90, 91, 123, 200])
    func past(minutes: Int) {
        let along = OwnTrail(minutes: minutes, target: 90).along
        #expect(along > 90)
        #expect(along >= Double(minutes))
        #expect(OwnTrail(minutes: 300, target: 90).along > along)
    }

    @Test(
        "the lifter on Train stays short of the flag until the target is met",
        arguments: [
            (0, 0), (45, 0.5), (90, 1), (300, 1),
        ])
    func share(minutes: Int, share: Double) {
        #expect(OwnTrail(minutes: minutes, target: 90).share == share)
        #expect(OwnTrail(minutes: 899, target: 900).share < 1)
    }

    @Test("a week that made it is at dusk, whatever the hour")
    func dusk() throws {
        let noon = try #require(Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: .now))
        #expect(OwnTrail(minutes: 20, target: 90).light(at: noon) == .day)
        #expect(OwnTrail(minutes: 90, target: 90).light(at: noon) == .dusk)
    }
}
