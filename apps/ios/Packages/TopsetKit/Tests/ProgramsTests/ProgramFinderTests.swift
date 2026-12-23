import Contracts
import Store
import Testing
import Training

@testable import Programs

@MainActor
@Suite("Program finder")
struct ProgramFinderTests {
    private func athlete(_ experience: Experience, days: [Weekday]) -> Athlete {
        let athlete = Athlete(id: "ath_01JBX0A7Q4M2W7D1B5R6K3N0PZ")
        athlete.experience = experience
        athlete.trainingDays = days
        return athlete
    }

    @Test("days are asked for only when they aren't known and the answer doesn't set them")
    func secondQuestion() {
        let finder = ProgramFinder()
        #expect(finder.needsDays(.muscle, athlete: nil))
        #expect(!finder.needsDays(.lessTime, athlete: nil))
        #expect(!finder.needsDays(.muscle, athlete: athlete(.intermediate, days: [.mon, .wed, .fri])))
    }

    @Test("a new lifter gets First Full Body, with what they asked for named as next")
    func newLifter() {
        let finder = ProgramFinder()
        #expect(finder.find(.upper, athlete: athlete(.new, days: [.mon, .wed, .fri])))
        #expect(finder.ready?.plan.name == "First Full Body")
        #expect(finder.after == "Bigger Upper Body")
        #expect(finder.find(.upper, athlete: athlete(.intermediate, days: [.mon, .wed, .fri])))
        #expect(finder.after == nil)
    }

    @Test("less time plans two days; another program from the list gets the whole week back")
    func change() throws {
        let finder = ProgramFinder()
        let lifter = athlete(.intermediate, days: [.mon, .tue, .thu, .fri])
        #expect(finder.find(.lessTime, athlete: lifter))
        #expect(finder.ready?.plan.days.count == 2)
        let muscle = try #require(ReadyProgram.asked(.muscle))
        #expect(finder.change(to: muscle, athlete: lifter))
        #expect(finder.ready?.plan.days.map(\.weekday) == [.mon, .tue, .thu, .fri])
    }

    @Test("days answered here plan the usual ones")
    func answeredDays() {
        let finder = ProgramFinder()
        #expect(finder.find(.muscle, days: 3, athlete: nil))
        #expect(finder.ready?.plan.days.map(\.weekday) == [.mon, .wed, .fri])
    }

    @Test("focus and length are kept when another program is picked")
    func adjust() throws {
        let finder = ProgramFinder()
        let lifter = athlete(.intermediate, days: [.mon, .tue, .thu, .fri])
        #expect(finder.find(.muscle, athlete: lifter))
        var block = finder.block
        block.toggle(.calves)
        block.weeks = 5
        #expect(finder.adjust(block))
        #expect(finder.ready?.plan.focus == ["calves"])
        let upper = try #require(ReadyProgram.asked(.upper))
        #expect(finder.change(to: upper, athlete: lifter))
        #expect(finder.ready?.plan.focus == ["calves"])
        #expect(finder.ready?.plan.weeks == 5)
    }
}
