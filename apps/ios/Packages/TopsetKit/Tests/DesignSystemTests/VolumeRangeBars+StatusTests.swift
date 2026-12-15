import Testing

@testable import DesignSystem

@Suite("Volume range bars")
struct VolumeRangeBarsTests {
    @Test("inside the band, both ends included, reads In range")
    func inRange() {
        #expect(VolumeRangeBars.Status(6, range: 6...12) == .inRange)
        #expect(VolumeRangeBars.Status(12, range: 6...12) == .inRange)
        #expect(VolumeRangeBars.Status(9, range: 6...12).words == "In range")
    }

    @Test("under the band counts the sets to its own floor")
    func under() {
        #expect(VolumeRangeBars.Status(4, range: 6...12) == .under(2))
        #expect(VolumeRangeBars.Status(6.5, range: 8...14).words == "1.5 to go")
    }

    @Test("past the band counts the sets over its top")
    func over() {
        #expect(VolumeRangeBars.Status(16, range: 8...14) == .over(2))
        #expect(VolumeRangeBars.Status(16, range: 8...14).words == "2 over")
    }

    @Test("a row's status uses its planned sets, not where it was")
    func rowStatus() {
        let row = VolumeRangeBars.Row("Hamstrings", before: 8, after: 4, range: 6...12)
        #expect(row.status == .under(2))
    }
}
