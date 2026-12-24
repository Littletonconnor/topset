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

    @Test func timeInEachZoneHoldsAReadingUntilTheNext() {
        let zones = HeartZones(maxBpm: 200)
        let beats = [(0.0, 125.0), (60, 145), (180, 90), (200, 185)].map { RunSplitter.Beat(at: $0.0, bpm: $0.1) }
        #expect(zones.seconds(beats, through: 260) == [0, 60, 120, 0, 60])
        // A last reading long before the end doesn't stand for all of it.
        #expect(zones.seconds([.init(at: 0, bpm: 125)], through: 3000) == [0, 300, 0, 0, 0])
        #expect(zones.seconds([.init(at: 0, bpm: 125)], through: 30) == nil)
        #expect(zones.seconds([], through: 3000) == nil)
    }

    @Test func maxComesFromAge() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let now = Date(timeIntervalSince1970: 1_797_724_800)  // December 2026
        #expect(HeartZones(birthYear: 1990, now: now, calendar: calendar).maxBpm == 184)
        #expect(HeartZones(birthYear: nil, now: now, calendar: calendar).maxBpm == 185)
    }
}
