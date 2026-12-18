import Testing

@testable import Home

@Suite("Records widget")
struct RecordsWidgetTests {
    @Test("a small widget shows load and reps without the RPE")
    func dropsRPE() {
        #expect(RecordsWidget.loadAndReps("65 × 11 @ 8") == "65 × 11")
        #expect(RecordsWidget.loadAndReps("BW × 12") == "BW × 12")
    }

    @MainActor
    @Test("hard sets name the muscle furthest behind, or say on track")
    func volumeVerdict() {
        let volume = [
            HomeData.Volume(group: "Back", sets: 12, target: 12), HomeData.Volume(group: "Chest", sets: 7, target: 10),
            HomeData.Volume(group: "Legs", sets: 8, target: 10),
        ]
        #expect(VolumeWidget.verdict(volume) == .neutral("Chest needs 3 more"))
        #expect(VolumeWidget.verdict([HomeData.Volume(group: "Back", sets: 12, target: 12)]) == .up("On track"))
        // The verdict reads every muscle the total counts, not only the first three.
        let fourth = volume + [HomeData.Volume(group: "Arms", sets: 2, target: 10)]
        #expect(VolumeWidget.verdict(fourth) == .neutral("Arms needs 8 more"))
        #expect(VolumeWidget.verdict([]) == nil)
    }
}
