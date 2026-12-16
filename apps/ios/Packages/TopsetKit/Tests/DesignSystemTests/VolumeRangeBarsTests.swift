import Testing

@testable import DesignSystem

@Suite("Volume range bars")
struct VolumeRangeBarsTests {
    @Test("under the band says how many sets to go")
    func under() {
        let state = Standing(sets: 4, range: 6...12)
        #expect(!state.inRange)
        #expect(state.words == "2 to go")
        #expect(state.systemImage == "arrow.up")
    }

    @Test("past the band says how many over")
    func over() {
        #expect(Standing(sets: 16.5, range: 8...14).words == "2.5 over")
    }

    @Test("both ends of the band count as in range")
    func edges() {
        #expect(Standing(sets: 10, range: 10...14).inRange)
        #expect(Standing(sets: 14, range: 10...14).inRange)
        #expect(Standing(sets: 12, range: 10...14).words == "In range")
    }
}
