import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

extension ProgramBookTests {
    private static let bench = "barbell-bench-press"

    /// Bench heavy on one weekday and light on another, three days apart.
    private func twoBenchDays(heavyOn heavy: Weekday, lightOn light: Weekday) -> ProgramSpec {
        var plan = Self.plan
        var days = [plan.days[0], plan.days[0]]
        for (index, pick) in [(heavy, "Heavy", 4, 6), (light, "Light", 8, 10)].enumerated() {
            days[index].weekday = pick.0
            days[index].name = pick.1
            days[index].prescriptions = [days[index].prescriptions[0]]
            days[index].prescriptions[0].reps = WireRange(min: Double(pick.2), max: Double(pick.3))
        }
        plan.days = days
        return plan
    }

    @Test("a lift's page opens it with the reps of the next day that has it, not the last one's")
    func nextOpeningReps() throws {
        let program = book.start(twoBenchDays(heavyOn: .mon, lightOn: .thu), startOn: Self.thisMonday)
        nextLoad(200, for: Self.bench)
        let calendar = try #require(program.calendar)
        let monday = calendar.firstDay.addingTimeInterval(12 * 3600)
        #expect(book.nextOpening(of: Self.bench, at: monday)?.reps == Bounds(min: 4, max: 6))
        let tuesday = monday.addingTimeInterval(86_400)
        #expect(book.nextOpening(of: Self.bench, at: tuesday)?.reps == Bounds(min: 8, max: 10))
        #expect(book.nextOpening(of: Self.bench, at: tuesday)?.loadLb == 200)
        #expect(book.nextOpening(of: "back-squat", at: monday) == nil)
    }

    @Test("a deload week opens a lift lighter on its own page too, and says why")
    func nextOpeningInDeload() throws {
        let start = try #require(Calendar.current.date(byAdding: .day, value: -35, to: Self.thisMonday))
        book.start(Self.plan, startOn: start)
        nextLoad(200, for: Self.bench)
        let lighter = try #require(book.nextOpening(of: Self.bench))
        #expect(lighter.loadLb == 180)
        #expect(lighter.because.hasPrefix("Deload week: 10% lighter"))
    }

    @Test("with no program the rule's next target stands")
    func noNextOpening() {
        nextLoad(200, for: Self.bench)
        #expect(book.nextOpening(of: Self.bench) == nil)
    }
}
