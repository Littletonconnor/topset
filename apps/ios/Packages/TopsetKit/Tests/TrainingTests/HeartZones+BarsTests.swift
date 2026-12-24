import Testing
import Training

@Suite("Time in each zone, as bars")
struct HeartZoneBarsTests {
    @Test("the hardest zone first, each against the longest")
    func bars() {
        let bars = HeartZones.bars([120, 360, 1020, 960, 240])
        #expect(bars.map(\.zone) == [5, 4, 3, 2, 1])
        #expect(bars.map(\.text) == ["4 min", "16 min", "17 min", "6 min", "2 min"])
        #expect(bars[2].share == 1)
        #expect(HeartZones.bars([]).isEmpty)
        #expect(HeartZones.bars([0, 0, 0, 0, 0]).isEmpty)
    }

    @Test("a length reads in hours and minutes")
    func length() {
        #expect(lengthText(49 * 60) == "49 min")
        #expect(lengthText(3 * 3600) == "3 h")
        #expect(lengthText(3599) == "1 h")
        #expect(lengthText(9300) == "2 h 35 min")
    }
}
