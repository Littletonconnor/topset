import Testing

@testable import HistoryFiles

@Suite("Load evidence")
struct LoadEvidenceTests {
    @Test(
        "only loads a pound gym can't make count as kilograms",
        arguments: [
            (61.25, true), (101.75, true), (14, true), (22, true), (58, true),
            (45, false), (135, false), (225, false), (102.5, false), (20, false), (62, false), (12.5, false),
        ])
    func kilogramOnly(load: Double, expected: Bool) {
        #expect(HistoryFile.LoadEvidence.isKilogramOnly(load) == expected)
    }

    @Test("kilograms need 30 weighted sets and a 10% share; otherwise nothing is said")
    func unit() {
        var short = HistoryFile.LoadEvidence()
        for _ in 0..<29 { short.add(14) }
        #expect(short.unit == nil)

        var wide = HistoryFile.LoadEvidence()
        for _ in 0..<27 { wide.add(135) }
        for _ in 0..<3 { wide.add(61.25) }
        #expect(wide.unit == .kilograms)

        var thin = HistoryFile.LoadEvidence()
        for _ in 0..<28 { thin.add(135) }
        for _ in 0..<2 { thin.add(61.25) }
        #expect(thin.unit == nil)
    }
}
