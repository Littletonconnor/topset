import Foundation
import Testing
import Training

@testable import Store

@MainActor
@Suite("Max day in words")
struct MaxDayTextTests {
    @Test("a short build-up numbers its own weeks from 1")
    func stretches() {
        let day = ProgramBookTests.day(40)
        #expect(
            MaxDayText.stretches(from: 1, to: day).map(\.title) == [
                "Weeks 1 to 3: build", "Weeks 4 and 5: one heavy rep", "Week 6: rest up",
            ])
        #expect(MaxDayText.stretches(from: 1, to: day)[0].detail == "Sets of 5, then 4, then 3")
        #expect(
            MaxDayText.stretches(from: 4, to: day).map(\.title) == ["Weeks 1 and 2: one heavy rep", "Week 3: rest up"])
        #expect(MaxDayText.title(from: 4) == "Three weeks to max day")
        #expect(MaxDayText.others(from: 3) == "Your other lifts stay the same until week 3.")
    }

    @Test("the result leads with the lift that beat its number by the most")
    func result() {
        var squat = ProgramBookMaxDayTests.squat
        var bench = ProgramBookMaxDayTests.bench
        squat.bestLb = 325
        bench.bestLb = 245
        let run = MaxDayRun(day: ProgramBookTests.day(40), startedOn: ProgramBookTests.day(0), lifts: [bench, squat])
        #expect(MaxDayText.headline(run) == "You squatted 325")
        #expect(MaxDayText.verdict(squat) == "10 lb more than expected")
        #expect(MaxDayText.verdict(bench) == "As expected")
        #expect(MaxDayText.verdict(ProgramBookMaxDayTests.deadlift) == "No attempt made today")
    }
}
