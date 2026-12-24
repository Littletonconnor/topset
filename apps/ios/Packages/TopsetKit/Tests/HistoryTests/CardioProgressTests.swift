import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("Cardio progress: is a ride or a class getting better")
struct CardioProgressTests {
    /// Friday, Jan 15, 2027.
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func piece(_ id: String, _ daysAgo: Int, minutes: Double?, metres: Double = 0) -> RunSummary {
        let start = now.addingTimeInterval(-Double(daysAgo) * 86_400)
        return RunSummary(
            workoutID: "\(id)\(daysAgo)", exerciseID: id, name: "", localDate: LocalDate.string(for: start),
            startedAt: start, metres: metres, seconds: minutes.map { $0 * 60 }, detail: nil, source: nil)
    }

    func ride(_ daysAgo: Int, miles: Double, minutes: Double? = 40) -> RunSummary {
        piece("stationary-bike", daysAgo, minutes: minutes, metres: miles * RunUnit.mi.metres)
    }

    func dots(_ runs: [RunSummary]) throws -> LiftDots {
        let id = try #require(runs.first?.exerciseID)
        guard case .dots(let dots) = CardioProgress(runs, exerciseID: id, since: .distantPast, now: now).chart else {
            throw Missing.dots
        }
        return dots
    }

    enum Missing: Error { case dots }

    @Test("a dot for every ride at its average speed, and how much faster it got")
    func speed() throws {
        let lift = try dots([ride(1, miles: 9), ride(8, miles: 8.4), ride(14, miles: 8)])
        #expect(lift.measure == .speed)
        #expect(lift.dots.map(\.value) == [12, 12.6, 13.5])
        #expect(lift.dots.last?.sets == "9 mi in 40:00")
        #expect(lift.now == 13.5)
        guard case .better(let size, _) = lift.change else {
            Issue.record("a faster ride is better")
            return
        }
        #expect(size == "1.5 mph")
        #expect(lift.frequency.detail == "3 rides")
    }

    @Test("an easy ride is a lower dot and never lowers the speed")
    func easyRide() throws {
        #expect(try dots([ride(1, miles: 7), ride(8, miles: 9), ride(15, miles: 8)]).now == 13.5)
    }

    @Test("a rower reads its 500 m time, where less is better")
    func rower() throws {
        let rows = [
            piece("rowing-machine", 1, minutes: 8, metres: 2000), piece("rowing-machine", 8, minutes: 9, metres: 2000),
        ]
        let lift = try dots(rows)
        #expect(lift.measure == .splitTime)
        #expect(lift.now == 120)
        guard case .better(let size, _) = lift.change else {
            Issue.record("less time is better")
            return
        }
        #expect(size == "0:15")
        let slower = LiftDots.change(lift.dots.reversed(), now: 135, .splitTime)
        #expect(slower == .note("0:15 slower \(ExerciseScreen.since(lift.dots[1].date))"))
        let piece = CardioPiece(rows[0], now: now)
        #expect(piece.value == "2:00")
        #expect(piece.unit == "/500 m")
    }

    @Test("back from a break, the best 500 m time still stands")
    func afterBreak() throws {
        let lift = try dots([
            piece("rowing-machine", 1, minutes: 9, metres: 2000), piece("rowing-machine", 40, minutes: 8, metres: 2000),
            piece("rowing-machine", 47, minutes: 10, metres: 2000),
        ])
        let day = now.addingTimeInterval(-40 * 86_400).formatted(.dateTime.month(.abbreviated).day())
        #expect(lift.change == .note("Your best is 2:00, from \(day)"))
    }

    @Test("a class with no distance is charted in time")
    func classes() {
        let runs = [2, 9, 16].map { piece("spin-bike", $0, minutes: 45) }
        guard
            case .weeks(let weeks) = CardioProgress(runs, exerciseID: "spin-bike", since: .distantPast, now: now).chart
        else {
            Issue.record("a class has no speed")
            return
        }
        #expect(weeks.recent == 3 * 45 * 60)
    }

    @Test("a distance typed once in a while doesn't hide the rest")
    func mostlyTime() {
        let runs = [ride(1, miles: 9)] + [5, 9, 16].map { piece("stationary-bike", $0, minutes: 30) }
        guard case .weeks = CardioProgress(runs, exerciseID: "stationary-bike", since: .distantPast, now: now).chart
        else {
            Issue.record("most of them have only time")
            return
        }
    }
}
