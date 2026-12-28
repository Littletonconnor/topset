import Foundation
import Testing

@testable import Contracts

@Suite("A weight for each set")
struct SetDoseTests {
    private static func sets(_ rows: [(Double, Double)]) -> [SetDose] {
        rows.map { SetDose(reps: WireRange(min: $0.1, max: $0.1), pct: $0.0) }
    }

    private func squat() throws -> Prescription {
        struct Version: Decodable { let days: [ProgramDay] }
        let data = try ProgramPlanTests.schemaFixture("ProgramVersion/five-three-one.json")
        let days = try WireFormat.decoder().decode(Version.self, from: data).days
        let encoded = try WireFormat.encoder().encode(days)
        #expect(try WireFormat.decoder().decode([ProgramDay].self, from: encoded) == days)
        return try #require(days.first?.prescriptions.first)
    }

    @Test("the schema's 5/3/1 squat decodes as one lift, round-trips, and each week runs its own sets")
    func fixture() throws {
        let squat = try squat()
        #expect(squat.bySet == Self.sets([(65, 5), (75, 5), (85, 5)]))
        let third = squat.inWeek(3)
        #expect(third.bySet == Self.sets([(75, 5), (85, 3), (95, 1)]))
        #expect(third.reps == WireRange(min: 1, max: 1))
        #expect(third.target == .percentOfE1RM(95, maxLb: 315))
        #expect(squat.inWeek(4) == squat)
    }

    @Test("a week with one percent does every set the same")
    func everySetWeek() throws {
        var squat = try squat()
        squat.byWeek = [WeekDose(week: 4, pct: 60)]
        #expect(squat.inWeek(4).bySet.isEmpty)
        #expect(squat.inWeek(4).target == .percentOfE1RM(60, maxLb: 315))
    }

    @Test("a patch's new sets lead the lift by the heaviest, and drop the weeks' own")
    func newSets() throws {
        var patch = PrescriptionPatch()
        patch.bySet = Self.sets([(90, 3), (70, 8)])
        let edited = patch.applied(to: try squat())
        #expect(edited.sets == 2)
        #expect(edited.reps == WireRange(min: 3, max: 3))
        #expect(edited.target == .percentOfE1RM(90, maxLb: 315))
        #expect(edited.byWeek.isEmpty)
        #expect(
            try WireFormat.decoder().decode(PrescriptionPatch.self, from: WireFormat.encoder().encode(patch)) == patch)
    }

    @Test("a new count makes every set the same; a new max or rest keeps each one")
    func settles() throws {
        let squat = try squat()
        #expect(PrescriptionPatch(sets: 4).applied(to: squat).bySet.isEmpty)
        let kept = PrescriptionPatch(target: .percentOfE1RM(85, maxLb: 330), restSeconds: .some(240)).applied(to: squat)
        #expect(kept.bySet == squat.bySet)
        #expect(kept.byWeek == squat.byWeek)
    }

    @Test("null makes every set the same")
    func cleared() throws {
        let patch = try WireFormat.decoder().decode(PrescriptionPatch.self, from: Data(#"{"by_set": null}"#.utf8))
        #expect(patch.applied(to: try squat()).bySet.isEmpty)
    }
}
