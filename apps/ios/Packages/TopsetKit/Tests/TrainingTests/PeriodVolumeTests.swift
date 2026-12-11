import Testing

@testable import Training

@Suite("Period volume")
struct PeriodVolumeTests {
    @Test("the group bands and band words match the fixture")
    func bands() throws {
        let doc = try rawFixture("bands")
        let targets = Dictionary(uniqueKeysWithValues: PeriodVolume.groupTargets.map { ($0.key.rawValue, $0.value) })
        try expectMatch(targets, doc["groups"], "groups")
        #expect(!doc["cases"].items.isEmpty)
        for testCase in doc["cases"].items {
            let hardSets: Double = try testCase["hard_sets"].decode()
            let range: Bounds = try testCase["range"].decode()
            try expectMatch(
                BandStatus(hardSets: hardSets, range: range), testCase["expected"], "\(hardSets) in \(range)")
        }
    }

    @Test("a range reads with an en dash")
    func rangeText() {
        #expect(PeriodVolume.text(Bounds(min: 10, max: 14)) == "10\u{2013}14")
    }
}
