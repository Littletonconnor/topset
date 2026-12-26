import Contracts
import Testing
import Training

@testable import Programs
@testable import Store

@Suite("Sets per muscle")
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
        #expect(MuscleSetsRow.most(lines) == 20)
    }

    @Test("the row names up to two muscles off their range, low ones first, and counts more")
    func summary() {
        #expect(
            MuscleSetsRow.summary([line(.chest, 12), line(.shoulders, 6), line(.calves, 8)])
                == "Shoulders and calves are low")
        #expect(MuscleSetsRow.summary([line(.chest, 6), line(.quads, 20)]) == "Chest is low")
        #expect(MuscleSetsRow.summary([line(.back, 20), line(.quads, 12)]) == "Back is high")
        #expect(MuscleSetsRow.summary([line(.back, 4), line(.quads, 5), line(.arms, 6)]) == "3 muscles are low")
        #expect(MuscleSetsRow.summary([line(.back, 12), line(.quads, 12)]) == "All 2 in range")
    }

    @Test("the folded row counts what is in range")
    func words() {
        #expect(MuscleSetsRow.inRangeText(6, of: 8) == "6 in range")
        #expect(MuscleSetsRow.inRangeText(8, of: 8) == "All 8 in range")
    }
}
