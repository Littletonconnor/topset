import Foundation
import Testing

@testable import HistoryFiles

@Suite("A checked log of pictures")
struct PictureLogTests {
    @Test("goes in as a file: oldest first, at noon, without lifts that lost their sets")
    func file() {
        let calendar = PictureReaderTests.calendar
        let set = PictureLog.LoggedSet(loadLb: 185, reps: 8)
        let log = PictureLog(workouts: [
            .init(
                name: "Push", day: PictureReaderTests.day(2026, 12, 21),
                lifts: [
                    .init(name: "Bench Press", sets: [set]), .init(name: "Dips", sets: []),
                ]),
            .init(name: nil, day: PictureReaderTests.day(2026, 12, 19), lifts: [.init(name: "Squat", sets: [set])]),
            .init(name: nil, day: nil, lifts: [.init(name: "Row", sets: [])]),
        ])
        let file = log.historyFile(calendar: calendar)
        #expect(file.source == .pictures)
        #expect(!file.needsUnit)
        #expect(file.workouts.map(\.name) == ["Workout", "Push"])
        #expect(file.workouts.last?.exercises.map(\.name) == ["Bench Press"])
        #expect(file.workouts.last?.startedAt == PictureReaderTests.day(2026, 12, 21))
    }
}
