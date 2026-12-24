import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("Cardio weeks: the time a class gets")
struct CardioWeeksTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func weeks(_ classes: [(daysAgo: Int, minutes: Double)]) -> CardioWeeks {
        let runs = classes.map { piece in
            let start = now.addingTimeInterval(-Double(piece.daysAgo) * 86_400)
            return RunSummary(
                workoutID: "w\(piece.daysAgo)", exerciseID: "spin-bike", name: "",
                localDate: LocalDate.string(for: start), startedAt: start, metres: 0, seconds: piece.minutes * 60,
                detail: nil, source: nil)
        }
        return CardioWeeks(runs, of: .class, now: now)
    }

    @Test("the last four weeks against the four before")
    func compared() {
        let more = weeks([(2, 45), (9, 45), (30, 45), (58, 45)])
        #expect(more.recent == 90 * 60)
        #expect(more.change == .better("45 min", since: "on the 4 weeks before"))
        #expect(weeks([(2, 45), (30, 45), (37, 45), (58, 45)]).change == .note("45 min less than the 4 weeks before"))
        #expect(weeks([(2, 45), (30, 45), (58, 45)]).change == .note("Same as the 4 weeks before"))
        #expect(more.chart.count == 12)
    }

    @Test("too new to compare, it counts the classes")
    func early() {
        #expect(weeks([(2, 45)]).change == .note("1 class"))
        #expect(weeks([(2, 45), (30, 45)]).change == .note("1 class"))
    }

    @Test("with none lately it names the last one")
    func lapsed() {
        let lapsed = weeks([(40, 45), (47, 45)])
        let day = now.addingTimeInterval(-40 * 86_400).formatted(.dateTime.month(.abbreviated).day())
        #expect(lapsed.recent == 0)
        #expect(lapsed.change == .note("Last class on \(day)"))
    }
}
