import Foundation
import Testing
import Training

@testable import HistoryFiles

@Suite("History file")
struct HistoryFileTests {
    static let utc = TimeZone(identifier: "UTC") ?? .current

    /// A kilogram load as Topset keeps it: in full, so it reads back as the lifter wrote it.
    static func pounds(_ kilograms: Double) -> Double { WeightUnit.kilograms.toPounds(kilograms) }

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

    /// MacroFactor's export as it arrives: UTF-8 written out again as if it
    /// were Latin-1, so the byte-order mark reads "ï»¿", a date with no time,
    /// and the machine's own weight in a column of its own.
    static let macroFactor = """
        ï»¿Date,Workout Duration,Workout,Exercise,Exercise Base Weight (kg),Set Type,Weight (kg),Reps,RIR,Duration,Distance short (m),Distance long (km)\r
        2026-12-01,3600,Push/Pull/Legs (Push),Bench Press (Barbell),,Warm-Up Set,60,5,,,,\r
        2026-12-01,3600,Push/Pull/Legs (Push),Bench Press (Barbell),,Standard Set,100,5,2,,,\r
        2026-12-01,3600,Push/Pull/Legs (Push),Leg Press,20,Standard Set,100,10,5,,,\r
        2026-12-01,3600,Push/Pull/Legs (Push),Plank,,Standard Set,,,,60,,\r
        2026-12-03,3000,Push/Pull/Legs (Pull),Deadlift (Barbell),,Failure Set,140,3,,,,\r
        """

    static let fitbod = """
        Date,Exercise,Reps,Weight(kg),Duration(s),Distance(m),Incline,Resistance,isWarmup,Note,multiplier
        2021-12-27 10:02:51 +0000,Back Squat,5,40,0,0,0,0,true,,1
        2021-12-27 10:05:10 +0000,Back Squat,5,100,0,0,0,0,false,,1
        2021-12-27 10:31:40 +0000,Dumbbell Bench Press,10,22.5,0,0,0,0,false,,2
        2021-12-29 09:00:00 +0000,Deadlift,3,140,0,0,0,0,false,,1
        """

    @Test("MacroFactor: mangled text repaired, day names, noon start, base weight added, RIR read as RPE")
    func macroFactor() throws {
        let file = try HistoryFile.read(Self.macroFactor, unit: .pounds, timeZone: Self.utc)
        #expect(file.source == .macroFactor)
        #expect(!file.needsUnit)
        #expect(file.workouts.map(\.name) == ["Push", "Pull"])
        #expect(file.skippedRows == 1)
        let push = try #require(file.workouts.first)
        #expect(Calendar(identifier: .gregorian).dateComponents(in: Self.utc, from: push.startedAt).hour == 12)
        #expect(push.endedAt == push.startedAt.addingTimeInterval(3600))
        let bench = try #require(push.exercises.first)
        #expect(bench.sets.map(\.isWarmup) == [true, false])
        #expect(bench.sets.map(\.loadLb) == [Self.pounds(60), Self.pounds(100)])
        #expect(bench.sets.map(\.rpe) == [nil, 8])
        let legPress = try #require(push.exercises.last)
        #expect(legPress.sets.first?.loadLb == Self.pounds(120))
        #expect(legPress.sets.first?.rpe == 6)
        #expect(file.workouts.last?.exercises.first?.sets.first?.rpe == 10)
    }

    @Test("Fitbod: kilograms always, zoned stamps, sets within three hours make one workout")
    func fitbod() throws {
        let file = try HistoryFile.read(Self.fitbod, unit: .pounds, timeZone: Self.utc)
        #expect(file.source == .fitbod)
        #expect(!file.needsUnit)
        #expect(file.workouts.count == 2)
        let first = try #require(file.workouts.first)
        #expect(first.exercises.map(\.name) == ["Back Squat", "Dumbbell Bench Press"])
        #expect(first.exercises.first?.sets.map(\.isWarmup) == [true, false])
        #expect(first.exercises.first?.sets.map(\.loadLb) == [Self.pounds(40), Self.pounds(100)])
    }

    @Test("a correctly encoded file is left as it is")
    func repairedOnlyWhenMangled() {
        #expect(HistoryFile.repaired("Date,Übung\n") == "Date,Übung\n")
        // Decoding drops the byte-order mark, or keeps it; either way the mangled one is gone.
        let repaired = HistoryFile.repaired("ï»¿Date,Weight")
        #expect(repaired.trimmingCharacters(in: CharacterSet(charactersIn: "\u{FEFF}")) == "Date,Weight")
    }

    @Test("a file of kilogram-only loads with no unit column reads as kilograms; round loads say nothing")
    func unitFromLoads() throws {
        let header = "Date,Workout Name,Exercise Name,Set Order,Weight,Reps\n"
        func rows(_ load: String) -> String {
            (1...30).map { "2024-03-\(String(format: "%02d", $0 % 28 + 1)) 07:00:00,Push,Curl,1,\(load),8" }
                .joined(separator: "\n")
        }
        #expect(try HistoryFile.read(header + rows("14"), timeZone: Self.utc).unitFromLoads == .kilograms)
        #expect(try HistoryFile.read(header + rows("135"), timeZone: Self.utc).unitFromLoads == nil)
    }

    @Test("Strong: workouts by start and name, warm-ups marked, timed rows left out, kilograms converted")
    func strong() throws {
        let file = try HistoryFile.read(Self.strong, unit: .kilograms, timeZone: Self.utc)
        #expect(file.source == .strong)
        #expect(file.needsUnit)
        #expect(file.workouts.map(\.name) == ["Push, heavy", "Pull"])
        #expect(file.skippedRows == 1)
        let bench = try #require(file.workouts.first?.exercises.first)
        #expect(bench.sets.map(\.isWarmup) == [true, false])
        #expect(bench.sets.map(\.loadLb) == [Self.pounds(60), Self.pounds(100)])
        #expect(bench.sets.map(\.rpe) == [nil, 8])
        let first = try #require(file.workouts.first)
        #expect(first.endedAt == first.startedAt.addingTimeInterval(3900))
        #expect(file.workouts.flatMap(\.exercises).flatMap(\.sets).count == 3)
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
        #expect(file.workouts.first?.exercises.first?.sets.first?.loadLb == Self.pounds(100))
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

extension HistoryFileTests {
    @Test("Superset marks become letters per workout: Topset's own, and Hevy's superset_id")
    func supersets() throws {
        let text = """
            started_at,ended_at,workout,exercise_id,exercise,set,type,load_lb,reps,rpe,superset
            2026-12-01T17:00:00Z,,Upper,barbell-bench-press,Bench Press,1,working,185,8,8,
            2026-12-01T17:00:00Z,,Upper,pull-up,Pull-Up,1,working,,8,8,A
            2026-12-01T17:00:00Z,,Upper,chest-dip,Dip,1,working,,10,8,A
            """
        #expect(
            try HistoryFile.read(text, timeZone: Self.utc).workouts[0].exercises.map(\.superset) == [nil, "A", "A"])
        let hevy = """
            "title","start_time","end_time","description","exercise_title","superset_id","exercise_notes","set_index","set_type","weight_lbs","reps","distance_miles","duration_seconds","rpe"
            "Arms","2 Mar 2024, 07:41","2 Mar 2024, 08:40","","Bicep Curl (Dumbbell)",3,"",0,"normal",30,10,,,
            "Arms","2 Mar 2024, 07:41","2 Mar 2024, 08:40","","Triceps Pushdown",3,"",0,"normal",50,12,,,
            "Arms","2 Mar 2024, 07:41","2 Mar 2024, 08:40","","Lateral Raise (Dumbbell)",,"",0,"normal",15,15,,,
            """
        #expect(
            try HistoryFile.read(hevy, timeZone: Self.utc).workouts[0].exercises.map(\.superset) == ["A", "A", nil])
    }
}
