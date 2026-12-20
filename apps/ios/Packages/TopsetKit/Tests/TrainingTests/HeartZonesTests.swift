import Foundation
import Testing
import Training

struct HeartZonesTests {
    @Test func zonesSplitMaxInTenths() {
        let zones = HeartZones(maxBpm: 200)
        #expect(zones.zone(of: 90) == nil)
        #expect(zones.zone(of: 100) == 1)
        #expect(zones.zone(of: 125) == 2)
        #expect(zones.zone(of: 156) == 3)
        #expect(zones.zone(of: 170) == 4)
        #expect(zones.zone(of: 185) == 5)
        #expect(zones.zone(of: 215) == 5)
    }

    @Test func maxComesFromAge() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let now = Date(timeIntervalSince1970: 1_797_724_800)  // December 2026
        #expect(HeartZones(birthYear: 1990, now: now, calendar: calendar).maxBpm == 184)
        #expect(HeartZones(birthYear: nil, now: now, calendar: calendar).maxBpm == 185)
    }
}
