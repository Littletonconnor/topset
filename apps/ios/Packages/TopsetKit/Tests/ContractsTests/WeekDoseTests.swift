import Foundation
import Testing

@testable import Contracts

@Suite("Weeks a program writes out")
struct WeekDoseTests {
    private let squat = Prescription(
        slotKey: "squat.1", exerciseID: "back-squat", sets: 4, reps: WireRange(min: 6, max: 6),
        target: .percentOfE1RM(70, maxLb: 315), rpe: WireRange(min: 7, max: 8),
        byWeek: [
            WeekDose(week: 2, reps: WireRange(min: 5, max: 5), pct: 75),
            WeekDose(week: 3, sets: 5, reps: WireRange(min: 3, max: 3), lastSet: .asManyAsPossible, pct: 80),
        ])

    @Test("a listed week runs its own numbers of the same max; any other runs as written")
    func inWeek() {
        let third = squat.inWeek(3)
        #expect(third.sets == 5)
        #expect(third.reps == WireRange(min: 3, max: 3))
        #expect(third.amrapLast)
        #expect(third.target == .percentOfE1RM(80, maxLb: 315))
        #expect(third.rpe == squat.rpe)
        #expect(squat.inWeek(1) == squat)
        #expect(squat.inWeek(4) == squat)
    }

    @Test("a patch's change holds in every week, and the rest of each week stays")
    func editHolds() {
        let edited = PrescriptionPatch(reps: .some(WireRange(min: 5, max: 5))).applied(to: squat)
        #expect(
            edited.byWeek == [
                WeekDose(week: 2, pct: 75), WeekDose(week: 3, sets: 5, lastSet: .asManyAsPossible, pct: 80),
            ])
        let rested = PrescriptionPatch(sets: 4, restSeconds: .some(180)).applied(to: squat)
        #expect(rested.byWeek == squat.byWeek)
    }

    @Test("a lift swapped to effort drops the percents, and a week left with nothing goes")
    func percentsGo() {
        let edited = PrescriptionPatch(reps: .some(WireRange(min: 8, max: 10)), target: .rpe).applied(to: squat)
        #expect(edited.byWeek == [WeekDose(week: 3, sets: 5, lastSet: .asManyAsPossible)])
    }

    @Test("a patch can write the weeks, or make them all the same")
    func patchWeeks() throws {
        let clear = try WireFormat.decoder().decode(PrescriptionPatch.self, from: Data(#"{"by_week": null}"#.utf8))
        #expect(clear.applied(to: squat).byWeek.isEmpty)
        let json = #"{"sets": 3, "by_week": [{"week": 2, "sets": 5}]}"#
        let patch = try WireFormat.decoder().decode(PrescriptionPatch.self, from: Data(json.utf8))
        #expect(patch.applied(to: squat).byWeek == [WeekDose(week: 2, sets: 5)])
        #expect(
            try WireFormat.decoder().decode(PrescriptionPatch.self, from: WireFormat.encoder().encode(patch)) == patch)
    }

    @Test("the schema's program with weeks written out decodes, and round-trips with no nulls inside a week")
    func fixture() throws {
        struct Version: Decodable { let days: [ProgramDay] }
        let data = try ProgramPlanTests.schemaFixture("ProgramVersion/coach-percent-weeks.json")
        let days = try WireFormat.decoder().decode(Version.self, from: data).days
        let lift = try #require(days.first?.prescriptions.first)
        #expect(lift.inWeek(3).target == .percentOfE1RM(85, maxLb: 315))
        #expect(lift.inWeek(3).reps == WireRange(min: 3, max: 3))
        let encoded = try WireFormat.encoder().encode(days)
        #expect(try WireFormat.decoder().decode([ProgramDay].self, from: encoded) == days)
        let text = try #require(String(bytes: encoded, encoding: .utf8))
        #expect(text.contains(#""by_week":null"#))
        #expect(!text.contains(#""pct":null"#))
    }
}
