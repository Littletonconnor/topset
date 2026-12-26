import Testing

@testable import DesignSystem

@MainActor
@Suite("A muscle's sets as a row of plates")
struct MuscleSleeveTests {
    private func row(_ after: Double, before: Double? = nil) -> MuscleSleeve.Row {
        .init("Back", exerciseID: "barbell-row", before: before, after: after, range: 10...16)
    }

    @Test("a muscle in its range says its sets; one outside says what to aim for")
    func words() {
        #expect(row(12).words == "12 sets")
        #expect(row(10).words == "10 sets" && row(16).words == "16 sets")
        #expect(row(8.5).words == "8.5 sets, aim for 10")
        #expect(row(20).words == "20 sets, aim for 16")
        #expect(row(1).words == "1 set, aim for 10")
        #expect(row(12).isInRange && !row(8.5).isInRange)
    }

    @Test("sets that move show both numbers")
    func moved() {
        #expect(row(7, before: 3).words == "3 → 7 sets")
        #expect(row(12, before: 9).spoken == "Back, 12 sets a week, was 9")
        #expect(row(7, before: 3).spoken == "Back, 7 sets a week, was 3, aim for 10")
    }

    @Test("a sleeve has room for the sets to add, and every row for the longest")
    func plates() {
        #expect(row(6).plates == 10 && row(12).plates == 12 && row(20).plates == 20)
        #expect(MuscleSleeves.most([row(6), row(14)]) == 14)
        #expect(MuscleSleeves.most([]) == 0)
    }
}
