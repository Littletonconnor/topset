import Contracts
import Foundation
import Store
import Testing

extension ProgramBookTests {
    @Test("a ramping program climbs a point of RPE by the last week before its deload")
    func rampClimbs() throws {
        var plan = Self.plan
        plan.ramp = true
        let program = book.start(plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        #expect(book.ramped(day, in: program, week: 1).prescriptions.map(\.rpe) == day.prescriptions.map(\.rpe))
        let fifth = book.ramped(day, in: program, week: 5).prescriptions
        #expect(fifth.map(\.rpe) == [WireRange(min: 9, max: 9), WireRange(min: 9, max: 9)])
        #expect(fifth.map(\.sets) == [3, 3])
        #expect(book.ramped(day, in: program, week: 6).prescriptions.map(\.rpe) == day.prescriptions.map(\.rpe))
    }

    @Test("a program that doesn't ramp runs as written every week")
    func noRamp() throws {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        #expect(book.ramped(day, in: program, week: 5) == day)
    }
}
