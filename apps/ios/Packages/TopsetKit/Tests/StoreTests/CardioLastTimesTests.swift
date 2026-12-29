import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("The last time of each kind of cardio")
struct CardioLastTimesTests {
    private static let now = Date(timeIntervalSince1970: 1_797_000_000)

    private func run(_ kind: CardioActivity, daysAgo: Int, metres: Double, seconds: Double? = 1200) -> RunSummary {
        let date = Self.now.addingTimeInterval(-86_400 * Double(daysAgo))
        return RunSummary(
            workoutID: "\(kind)\(daysAgo)", exerciseID: kind.exerciseID, name: "",
            localDate: LocalDate.string(for: date),
            startedAt: date, metres: metres, seconds: seconds)
    }

    private func text(_ kind: CardioActivity, _ runs: [RunSummary]) -> String? {
        CardioLastTimes(runs, unit: .pounds, now: Self.now).text(for: kind)
    }

    @Test("says how far, or how long for a class, and the day")
    func words() {
        let mile = 1609.344
        #expect(text(.outdoorRun, [run(.outdoorRun, daysAgo: 0, metres: mile * 4)]) == "4 mi today")
        #expect(text(.outdoorRun, [run(.outdoorRun, daysAgo: 1, metres: mile * 4)]) == "4 mi yesterday")
        let class3 = run(.spinClass, daysAgo: 3, metres: 0, seconds: 2400)
        let day = class3.startedAt.formatted(.dateTime.weekday(.wide))
        #expect(text(.spinClass, [class3]) == "40 min, \(day)")
        let old = run(.treadmillRun, daysAgo: 9, metres: mile * 2)
        #expect(
            text(.treadmillRun, [old]) == "2 mi, \(old.startedAt.formatted(.dateTime.month(.abbreviated).day()))")
    }

    @Test("the newest of its own kind, and nothing before the first")
    func newest() {
        let runs = [
            run(.outdoorWalk, daysAgo: 0, metres: 1609.344), run(.outdoorRun, daysAgo: 1, metres: 1609.344 * 3),
            run(.outdoorRun, daysAgo: 2, metres: 1609.344 * 5),
        ]
        #expect(text(.outdoorRun, runs) == "3 mi yesterday")
        #expect(text(.rower, runs) == nil)
        #expect(CardioLastTimes().text(for: .outdoorRun) == nil)
    }
}
