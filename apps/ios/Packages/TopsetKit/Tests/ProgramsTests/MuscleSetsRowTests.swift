import Contracts
import Testing
import Training

@testable import Programs
@testable import Store

@Suite("Check-in: sets per muscle")
struct MuscleSetsRowTests {
    private func line(_ group: MuscleGroup, _ sets: Double) -> WeeklyCheckIn.MuscleLine {
        WeeklyCheckIn.MuscleLine(group: group, sets: sets, band: Bounds(min: 10, max: 16), answer: .keep)
    }

    @Test("muscles off their range come first, the furthest off leading; the rest fold away")
    func split() {
        let lines = [line(.chest, 12), line(.back, 9), line(.quads, 20), line(.arms, 10)]
        let (off, inRange) = MuscleSetsRow.split(lines)
        #expect(off.map(\.group) == [.quads, .back])
        #expect(inRange.map(\.group) == [.chest, .arms])
        #expect(MuscleSetsRow.top(lines) == 20)
    }

    @Test("the folded row counts what is in range")
    func words() {
        #expect(MuscleSetsRow.inRangeText(6, of: 8) == "6 in range")
        #expect(MuscleSetsRow.inRangeText(8, of: 8) == "All 8 in range")
    }
}
