import Foundation
import Testing

@testable import HistoryFiles

@Suite("History file from a workbook")
struct HistoryFileWorkbookTests {
    @Test("MacroFactor workbook: the Workout Log sheet is found past other sheets and read like the CSV")
    func macroFactorWorkbook() throws {
        let file = try HistoryFile.read(WorkbookTests.macroFactor, unit: .kilograms, timeZone: HistoryFileTests.utc)
        #expect(file.source == .macroFactor)
        #expect(!file.needsUnit)
        let workout = try #require(file.workouts.first)
        #expect(file.workouts.count == 1)
        #expect(workout.name == "Day 1")
        #expect(
            Calendar(identifier: .gregorian).dateComponents(in: HistoryFileTests.utc, from: workout.startedAt).day == 1)
        #expect(workout.endedAt == workout.startedAt.addingTimeInterval(3600))
        let bench = try #require(workout.exercises.first)
        #expect(bench.sets.map(\.isWarmup) == [true, false])
        #expect(bench.sets.map(\.loadLb) == [135, 225])
        #expect(bench.sets.map(\.rpe) == [nil, 8])
    }

    @Test("a workbook's header may sit under a title row")
    func workbookTitleRow() throws {
        let xml = """
            <row r="1"><c r="A1" t="inlineStr"><is><t>My training</t></is></c></row>
            <row r="2"><c r="A2" t="s"><v>0</v></c><c r="B2" t="s"><v>1</v></c><c r="C2" t="s"><v>2</v></c><c r="D2" t="s"><v>3</v></c></row>
            <row r="3"><c r="A3" t="s"><v>4</v></c><c r="B3" t="s"><v>5</v></c><c r="C3"><v>225</v></c><c r="D3"><v>5</v></c></row>
            """
        let data = WorkbookTests.stored(
            sheets: [("Sheet1", xml)], strings: ["Date", "Exercise", "Weight (lbs)", "Reps", "2026-12-01", "Squat"])
        let file = try HistoryFile.read(data, timeZone: HistoryFileTests.utc)
        #expect(file.workouts.first?.exercises.first?.sets.first?.loadLb == 225)
    }

    @Test("a workbook with no sheet of sets says so, apart from an unknown file")
    func workbookWithoutWorkouts() {
        let xml = #"<row r="1"><c r="A1" t="s"><v>0</v></c><c r="B1" t="s"><v>1</v></c></row>"#
        let data = WorkbookTests.stored(sheets: [("Quick Export", xml)], strings: ["Date", "Calories"])
        #expect(throws: HistoryFile.Problem.noWorkoutSheet) { try HistoryFile.read(data) }
        #expect(throws: HistoryFile.Problem.unknownFormat) { try HistoryFile.read(Data("hello\nworld".utf8)) }
        #expect(throws: HistoryFile.Problem.unknownFormat) { try HistoryFile.read(Data([0x50, 0x4B, 0x03, 0x04, 0])) }
    }

    @Test("CSV bytes read the same as CSV text")
    func csvData() throws {
        let file = try HistoryFile.read(Data(HistoryFileTests.hevy.utf8), timeZone: HistoryFileTests.utc)
        #expect(file.source == .hevy)
        #expect(file.workouts.count == 1)
    }
}
