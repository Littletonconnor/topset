import Foundation
import Testing

@testable import HistoryFiles

@Suite("Workouts from pictures")
struct PictureReaderTests {
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = HistoryFileTests.utc
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }

    static func day(_ year: Int, _ month: Int, _ day: Int) -> Date? {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))
    }

    /// Lines down a picture; a bar parts the pieces side by side in one.
    static func picture(_ lines: String) -> [PictureText] {
        lines.split(separator: "\n", omittingEmptySubsequences: false).enumerated().flatMap { row, line in
            line.split(separator: "|").enumerated().map { column, text in
                PictureText(
                    text.trimmingCharacters(in: .whitespaces), x: Double(column) * 0.25, y: Double(row) * 0.03,
                    width: 0.2, height: 0.02)
            }
        }
    }

    private func read(_ pictures: String..., unit: HistoryFile.Unit = .pounds) -> [PictureLog.Workout] {
        let known: Set<String> = ["bench press", "bench press (barbell)", "squat", "lat pulldown", "pull up"]
        let reader = PictureReader(unit: unit, now: Self.day(2026, 12, 25) ?? .now, calendar: Self.calendar) {
            known.contains($0.lowercased())
        }
        return reader.read(pictures.map(Self.picture)).workouts
    }

    private func words(_ lift: PictureLog.Lift?) -> String {
        guard let lift else { return "" }
        let sets = lift.sets.map { set in
            let load = set.loadLb.map { "\(($0 * 10).rounded() / 10)x" } ?? ""
            return (set.isWarmup ? "w" : "") + load + "\(set.reps)" + (set.rpe.map { "@\(Int($0))" } ?? "")
        }
        return lift.name + ": " + sets.joined(separator: ", ")
    }

    @Test("a list of sets under each lift, with the title and the day")
    func list() {
        let workouts = read(
            """
            9:41
            Push Day
            Monday, Dec 21, 2026
            1h 5m | 12,450 lb | 2 PRs
            Bench Press (Barbell)
            W | 95 lb × 10
            1 | 185 lb × 8 @ 8
            2 | 185 lb × 7 @ 9
            Lat Pulldown
            Felt good today
            1 | 140 lb × 9
            """)
        #expect(workouts.count == 1)
        #expect(workouts.first?.name == "Push Day")
        #expect(workouts.first?.day == Self.day(2026, 12, 21))
        #expect(
            workouts.first?.lifts.map { words($0) } == [
                "Bench Press (Barbell): w95.0x10, 185.0x8@8, 185.0x7@9", "Lat Pulldown: 140.0x9",
            ])
    }

    @Test("a table of numbers under SET, PREVIOUS, KG and REPS")
    func table() {
        let workouts = read(
            """
            Bench Press (Barbell)
            Rest Timer: 2min 0s
            SET | PREVIOUS | KG | REPS
            1 | 80kg x 8 | 82,5 | 8
            2 | 80kg x 8 | 85 | 6
            Pull Up
            SET | KG | REPS
            1 | - | 12
            """)
        #expect(
            workouts.first?.lifts.map { words($0) } == [
                "Bench Press (Barbell): 181.9x8, 187.4x6", "Pull Up: 12",
            ])
        #expect(workouts.first?.day == nil)
    }

    @Test("a notebook: the lift and its sets on one line")
    func notebook() {
        let workouts = read(
            """
            12/19
            Squat 245 x 7, 6, 6
            Bench 3x8 @ 185
            Curls - 35x10, 35x9
            Pull up x 12
            """)
        #expect(
            workouts.first?.lifts.map { words($0) } == [
                "Squat: 245.0x7, 245.0x6, 245.0x6", "Bench: 185.0x8, 185.0x8, 185.0x8", "Curls: 35.0x10, 35.0x9",
                "Pull up: 12",
            ])
    }

    @Test("reps first, when the unit says which number is the weight")
    func repsFirst() {
        let workouts = read("Squat\n8 reps x 100 kg\n8 x 100 kg\nBench Press\n10 reps · 135 lbs")
        #expect(workouts.first?.lifts.map { words($0) } == ["Squat: 220.5x8, 220.5x8", "Bench Press: 135.0x10"])
    }

    @Test("a long workout over two pictures is one, and a lift in both isn't doubled")
    func scrolled() {
        let workouts = read(
            "Dec 21\nBench Press\n185 x 8\n185 x 8\nSquat\n245 x 7", "Squat\n245 x 7\n245 x 6\nLat Pulldown\n140 x 9",
            "Dec 19\nSquat\n240 x 7")
        #expect(workouts.count == 2)
        #expect(
            workouts.first?.lifts.map { words($0) } == [
                "Bench Press: 185.0x8, 185.0x8", "Squat: 245.0x7, 245.0x6", "Lat Pulldown: 140.0x9",
            ])
        #expect(workouts.last?.day == Self.day(2026, 12, 19))
    }

    @Test("pictures with no day are apart when each has its own title, and one workout when they don't")
    func noDays() {
        let apart = read("Push\nBench Press\n185 x 8", "Pull\nLat Pulldown\n140 x 9")
        #expect(apart.map(\.name) == ["Push", "Pull"])
        #expect(read("Push\nBench Press\n185 x 8", "Lat Pulldown\n140 x 9").count == 1)
    }

    @Test("a history page with several days is several workouts")
    func severalDays() {
        let workouts = read("Dec 21\nBench Press\n185 x 8\nDec 19\nSquat\n245 x 7")
        #expect(workouts.map(\.day) == [Self.day(2026, 12, 21), Self.day(2026, 12, 19)])
    }

    @Test("bare numbers are in the lifter's own unit")
    func ownUnit() {
        #expect(read("Squat\n100 x 5", unit: .kilograms).first?.lifts.map { words($0) } == ["Squat: 220.5x5"])
    }

    @Test("faint letters and a weight with a digit too many are marked to check")
    func unsure() {
        let odd = read("Bench Press\n185 x 8\n1850 x 8\n185 x 7")
        #expect(odd.first?.lifts.first?.sets.map(\.isUnsure) == [false, true, false])
        let faint = PictureReader(unit: .pounds) { _ in true }.read([
            [
                PictureText("Squat", x: 0, y: 0, width: 0.2, height: 0.02),
                PictureText("245 x 7", x: 0, y: 0.05, width: 0.2, height: 0.02, confidence: 0.3),
            ]
        ])
        #expect(faint.workouts.first?.lifts.first?.isUnsure == true)
    }

    @Test("a picture with no sets brings nothing")
    func nothing() {
        #expect(read("Hello\nWorld").isEmpty)
        #expect(read("9:41\nTotal volume 12,450 lb\nDuration 1h 5m").isEmpty)
    }
}

extension PictureReaderTests {
    @Test("a split's day is the title even when it reads like a lift, and a note under a lift never is")
    func titles() {
        let reader = PictureReader(unit: .pounds, now: Self.day(2026, 12, 25) ?? .now, calendar: Self.calendar) {
            ["push", "leg day", "bench press"].contains($0.lowercased())
        }
        func first(_ picture: String) -> PictureLog.Workout? { reader.read([Self.picture(picture)]).workouts.first }
        #expect(first("Push\nBench Press\nFelt good\n185 x 8")?.name == "Push")
        #expect(first("Bench Press\nFelt good\n185 x 8")?.name == nil)
        #expect(first("Leg day\nMy own squat\n185 x 8")?.lifts.map(\.name) == ["My own squat"])
    }
}

extension PictureReaderTests {
    @Test("sets at the top of a picture, under no name, go on from the lift the last one ended in")
    func midLift() {
        let workouts = read("Dec 21\nSquat\n245 x 8\n245 x 7", "245 x 7\n245 x 6\nLat Pulldown\n140 x 9")
        #expect(workouts.count == 1)
        #expect(
            workouts.first?.lifts.map { words($0) } == ["Squat: 245.0x8, 245.0x7, 245.0x6", "Lat Pulldown: 140.0x9"])
        // One set twice, or two alike? The lifter is asked.
        #expect(workouts.first?.lifts.first?.sets.map(\.isUnsure) == [false, true, true])
        // Only sets in the second picture.
        let only = read("Squat\n245 x 8", "245 x 6")
        #expect(only.first?.lifts.map { words($0) } == ["Squat: 245.0x8, 245.0x6"])
    }

    @Test("sets under no name with no lift before them are left out")
    func noLiftBefore() {
        #expect(read("245 x 7").isEmpty)
        #expect(read("245 x 7\nSquat\n240 x 7").first?.lifts.map { words($0) } == ["Squat: 240.0x7"])
        let otherDay = read("Dec 21\nSquat\n245 x 8", "Dec 19\n240 x 7")
        #expect(otherDay.first?.lifts.map { words($0) } == ["Squat: 245.0x8"])
        #expect(otherDay.count == 1)
    }
}
