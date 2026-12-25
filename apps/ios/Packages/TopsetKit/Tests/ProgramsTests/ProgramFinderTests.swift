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
    func newLifter() async {
        let finder = ProgramFinder()
        #expect(await finder.find(.upper, athlete: athlete(.new, days: [.mon, .wed, .fri])))
        #expect(finder.ready?.plan.name == "First Full Body")
        #expect(finder.after == "Bigger Upper Body")
        #expect(await finder.find(.upper, athlete: athlete(.intermediate, days: [.mon, .wed, .fri])))
        #expect(finder.after == nil)
    }

    @Test("less time plans two days; another program from the list gets the whole week back")
    func change() async throws {
        let finder = ProgramFinder()
        let lifter = athlete(.intermediate, days: [.mon, .tue, .thu, .fri])
        #expect(await finder.find(.lessTime, athlete: lifter))
        #expect(finder.ready?.plan.days.count == 2)
        let muscle = try #require(ReadyProgram.asked(.muscle))
        #expect(await finder.change(to: muscle, athlete: lifter))
        #expect(finder.ready?.plan.days.map(\.weekday) == [.mon, .tue, .thu, .fri])
    }

    @Test("days answered here plan the usual ones")
    func answeredDays() async {
        let finder = ProgramFinder()
        #expect(await finder.find(.muscle, days: 3, athlete: nil))
        #expect(finder.ready?.plan.days.map(\.weekday) == [.mon, .wed, .fri])
    }

    @Test("a program picked from the shelves needs no questions first, and drops a muscle it has no lift for")
    func fromShelves() async throws {
        let finder = ProgramFinder()
        let bands = try #require(ReadyProgram.all.first { $0.id == "just-bands" })
        #expect(await finder.change(to: bands, athlete: nil))
        #expect(finder.ready?.plan.days.map(\.weekday) == [.mon, .wed, .fri])
        var block = finder.block
        block.toggle(.sideDelts)
        #expect(await finder.adjust(block))
        let bar = try #require(ReadyProgram.all.first { $0.id == "no-weights" })
        #expect(await finder.change(to: bar, athlete: nil))
        #expect(finder.ready?.plan.focus.isEmpty == true)
        #expect(ReadyLibraryScreen.detail(bands) == "3 days a week")
    }

    @Test("focus and length are kept when another program is picked")
    func adjust() async throws {
        let finder = ProgramFinder()
        let lifter = athlete(.intermediate, days: [.mon, .tue, .thu, .fri])
        #expect(await finder.find(.muscle, athlete: lifter))
        var block = finder.block
        block.toggle(.calves)
        block.weeks = 5
        #expect(await finder.adjust(block))
        #expect(finder.ready?.plan.focus == ["calves"])
        let upper = try #require(ReadyProgram.asked(.upper))
        #expect(await finder.change(to: upper, athlete: lifter))
        #expect(finder.ready?.plan.focus == ["calves"])
        #expect(finder.ready?.plan.weeks == 5)
    }

    @Test("two answers tapped before the first is ready open one program, the last")
    func lastTapCounts() async {
        let finder = ProgramFinder()
        let lifter = athlete(.intermediate, days: [.mon, .tue, .thu, .fri])
        let first = Task.immediate { await finder.find(.muscle, athlete: lifter) }
        let last = Task.immediate { await finder.find(.upper, athlete: lifter) }
        #expect(await !first.value)
        #expect(await last.value)
        #expect(finder.ready?.program.id == ReadyProgram.asked(.upper)?.id)
    }
}
