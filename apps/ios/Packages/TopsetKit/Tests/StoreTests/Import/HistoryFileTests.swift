import Foundation
import Testing

@testable import Store

@Suite("History file")
struct HistoryFileTests {
    static let utc = TimeZone(identifier: "UTC") ?? .current

    static let strong = """
        Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Reps,Distance,Seconds,Notes,Workout Notes,RPE
        2024-03-02 07:41:12,"Push, heavy",1h 5m,Bench Press (Barbell),W,60,5,0,0,,,
        2024-03-02 07:41:12,"Push, heavy",1h 5m,Bench Press (Barbell),1,100,5,0,0,,,8
        2024-03-02 07:41:12,"Push, heavy",1h 5m,Plank,1,0,0,0,60,,,
        2024-03-04 18:00:00,Pull,45m,Deadlift (Barbell),1,140,3,0,0,,,9.5
        """

    static let hevy = """
        "title","start_time","end_time","description","exercise_title","superset_id","exercise_notes","set_index","set_type","weight_lbs","reps","distance_miles","duration_seconds","rpe"
        "Legs","2 Mar 2024, 07:41","2 Mar 2024, 08:40","","Squat (Barbell)",,"",0,"warmup",135,5,,,
        "Legs","2 Mar 2024, 07:41","2 Mar 2024, 08:40","","Squat (Barbell)",,"",1,"normal",225,5,,,8.3
        """

    @Test("Strong: workouts by start and name, warm-ups marked, timed rows left out, kilograms converted")
    func strong() throws {
        let file = try HistoryFile.read(Self.strong, unit: .kilograms, timeZone: Self.utc)
        #expect(file.source == .strong)
        #expect(file.needsUnit)
        #expect(file.workouts.map(\.name) == ["Push, heavy", "Pull"])
        #expect(file.skippedRows == 1)
        let bench = try #require(file.workouts.first?.exercises.first)
        #expect(bench.sets.map(\.isWarmup) == [true, false])
        #expect(bench.sets.map(\.loadLb) == [132.3, 220.5])
        #expect(bench.sets.map(\.rpe) == [nil, 8])
        let first = try #require(file.workouts.first)
        #expect(first.endedAt == first.startedAt.addingTimeInterval(3900))
        #expect(file.summary(calendar: Calendar(identifier: .gregorian)).sets == 3)
    }

    @Test("Hevy: pounds from the header, its date format, RPE snapped to the scale")
    func hevy() throws {
        let file = try HistoryFile.read(Self.hevy, unit: .kilograms, timeZone: Self.utc)
        #expect(file.source == .hevy)
        #expect(!file.needsUnit)
        let squat = try #require(file.workouts.first?.exercises.first)
        #expect(squat.name == "Squat (Barbell)")
        #expect(squat.sets.map(\.loadLb) == [135, 225])
        #expect(squat.sets.map(\.rpe) == [nil, 8])
        #expect(file.workouts.first?.endedAt == file.workouts.first?.startedAt.addingTimeInterval(3540))
    }

    @Test("Topset's own CSV reads back with its exercise ids")
    func topset() throws {
        let text = """
            started_at,ended_at,workout,exercise_id,exercise,set,type,load_lb,reps,rpe
            2026-12-07T17:00:00Z,,Upper,barbell-bench-press,Barbell Bench Press,1,working,185,8,8
            """
        let file = try HistoryFile.read(text, timeZone: Self.utc)
        #expect(file.source == .csv)
        #expect(file.workouts.first?.exercises.first?.exerciseID == "barbell-bench-press")
        #expect(file.workouts.first?.exercises.first?.sets.first?.loadLb == 185)
    }

    @Test("a unit in brackets in the header is read, so the lifter isn't asked")
    func bracketedUnit() throws {
        let text = "Date,Exercise Name,Weight (kg),Reps\n2024-03-02 07:41:12,Deadlift (Barbell),100,5\n"
        let file = try HistoryFile.read(text, unit: .pounds, timeZone: Self.utc)
        #expect(!file.needsUnit)
        #expect(file.workouts.first?.exercises.first?.sets.first?.loadLb == 220.5)
    }

    @Test("an unknown header, and a header with no rows, are refused")
    func refused() {
        #expect(throws: HistoryFile.Problem.unknownFormat) { try HistoryFile.read("name,score\nA,1") }
        #expect(throws: HistoryFile.Problem.empty) { try HistoryFile.read("Date,Exercise,Reps\n") }
        #expect(throws: HistoryFile.Problem.empty) { try HistoryFile.read("") }
    }

    @Test("RPE: whole numbers, a half step rounds up, outside 6 to 10 dropped")
    func rpe() {
        #expect(HistoryFile.Builder.rpe(5) == nil)
        #expect(HistoryFile.Builder.rpe(6.5) == 7)
        #expect(HistoryFile.Builder.rpe(8.5) == 9)
        #expect(HistoryFile.Builder.rpe(9.4) == 9)
        #expect(HistoryFile.Builder.rpe(11) == nil)
    }
}
